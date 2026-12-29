import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/permission_details.dart';
import 'package:jarwo_terminal_mobile/presentation/work/decision/choice.dart';
import 'package:jarwo_terminal_mobile/presentation/work/decision/decision_slider.dart';
import 'package:jarwo_terminal_mobile/presentation/work/decision/liquid.dart';
import 'package:jarwo_terminal_mobile/presentation/work/decision/reasons.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_body.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_item.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_links.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_row.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_scope.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// Where the page stands: the slider waits, the PC carries the answer out, it
/// is done, a reason is asked for, or the reason was sent.
enum _Phase { asking, pouring, done, why, sent }

/// The bar above the text and the slider's room below it.
const _top = 52.0, _bottom = 98.0;

/// One item of the inbox, grown out of its row. A slider decides it: the
/// liquid covers the page while the PC does the work, and goes back down when
/// the PC refuses.
@RoutePage()
class WorkItemScreen extends StatefulWidget {
  const WorkItemScreen({super.key, required this.item});

  /// The item as its row showed it.
  final WorkItem item;

  static const opens = Duration(milliseconds: 460);
  static const closes = Duration(milliseconds: 420);

  /// The page itself only fades in: what is seen is the row that grows.
  static Widget transition(
    BuildContext context,
    Animation<double> a,
    Animation<double> b,
    Widget child,
  ) => FadeTransition(
    opacity: CurvedAnimation(parent: a, curve: const Interval(.55, 1)),
    child: child,
  );

  @override
  State<WorkItemScreen> createState() => _WorkItemScreenState();
}

class _WorkItemScreenState extends State<WorkItemScreen>
    with TickerProviderStateMixin {
  AnimationController _controller(int ms) => AnimationController(
    vsync: this,
    duration: Duration(milliseconds: ms),
  );

  late final _wave = _controller(1900);

  /// From the slider to a page of liquid, one part after the other: the ring
  /// closes into the knob, the slider floods, and only then the page rises.
  /// Nothing of the slider is left on the moving page.
  late final _open = _controller(960);
  static const _ringGoes = Interval(0, .2, curve: Curves.easeInOut);
  static const _flood = Interval(.16, .48, curve: Curves.easeInOut);
  static const _melting = Interval(.48, 1, curve: Curves.easeInOutCubic);
  static const _rises = Duration(milliseconds: 460);

  /// The surface, as a part of the page's height.
  late final _level = AnimationController.unbounded(vsync: this, value: 0);
  late final _tick = _controller(520);

  /// The slider and the close button: in once the card has landed, out before
  /// it leaves.
  late final _tools = _controller(240);

  final _slider = GlobalKey<DecisionSliderState>(), _question = GlobalKey();
  final _scroll = ScrollController();
  Animation<double>? _route;
  Rect _pill = Rect.zero;
  double _from = 0, _to = 1;

  late WorkItem _item = widget.item;
  _Phase _phase = _Phase.asking;
  Choice? _choice;

  /// The answer on its way: yes or no, and how it ended.
  bool _yes = true, _sending = false;
  Outcome _outcome = const Outcome('');
  String _error = '';
  bool _acknowledged = false;

  /// Files the worker changed; null until the PC has said.
  int? _files;

  @override
  void initState() {
    super.initState();
    unawaited(_countFiles());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route ??= ModalRoute.of(context)!.animation!..addStatusListener(_landed);
    if (_route!.isCompleted) unawaited(_tools.forward());
    // The keyboard under the note lifts the question with it.
    MediaQuery.viewInsetsOf(context);
    if (_phase == _Phase.why) _raiseQuestion();
  }

  void _landed(AnimationStatus s) {
    if (s == AnimationStatus.completed && mounted) unawaited(_tools.forward());
  }

  @override
  void dispose() {
    _route?.removeStatusListener(_landed);
    for (final c in [_wave, _open, _level, _tick, _tools]) {
      c.dispose();
    }
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _countFiles() async {
    final client = context.read<TerminalCubit>();
    final session = _item.card?.session ?? '';
    if (client.state.session(session) == null ||
        !client.state.capabilities.contains('files')) {
      return;
    }
    try {
      final data = await client.request('files', {'id': session});
      if (mounted) setState(() => _files = objects(data['changes']).length);
    } on Object {
      // The link still opens the list, which says what went wrong.
    }
  }

  /// Without bounce, and it keeps the speed it has: a new target never jerks.
  void _flow(double to, double speed) => unawaited(
    _level.animateWith(
      SpringSimulation(
        SpringDescription(
          mass: 1,
          stiffness: speed * speed,
          damping: 2 * speed,
        ),
        _level.value,
        to,
        _level.velocity,
        tolerance: const Tolerance(distance: .0005, velocity: .001),
      ),
    ),
  );

  /// The liquid starts as the slider itself.
  void _begin(_Phase next, {required bool yes}) {
    final box = _slider.currentContext!.findRenderObject()! as RenderBox;
    _pill = box.localToGlobal(Offset.zero) & box.size;
    _from = 1 - _pill.top / MediaQuery.sizeOf(context).height;
    _level.value = _from;
    _tick.value = 0;
    setState(() {
      _phase = next;
      _yes = yes;
      _error = '';
    });
    unawaited(_wave.repeat());
    unawaited(_open.forward(from: 0));
  }

  Future<void> _decide(Choice choice, {required bool yes}) async {
    final ask = _item.permission;
    if (yes && ask != null && !await confirmRisky(context, ask.command)) {
      _slider.currentState?.back();
      return;
    }
    if (!mounted) return;
    if (!yes && choice.onNo == null) return _askWhy();
    final answer = (yes ? choice.onYes : choice.onNo!)(context);
    _begin(_Phase.pouring, yes: yes);
    await Future<void>.delayed(_rises);
    if (!mounted) return;
    _flow(.8, 2.3);
    // The PC may answer at once; the ring is still to be seen.
    final (outcome, _) = await (
      answer,
      Future<void>.delayed(const Duration(milliseconds: 1300)),
    ).wait;
    if (!mounted) return;
    if (!outcome.ok) {
      await _backOut();
      if (mounted) _tell(outcome.error);
      return;
    }
    _outcome = outcome;
    _flow(1.2, 3.2);
    while (mounted && _level.value < 1.05) {
      await Future<void>.delayed(const Duration(milliseconds: 16));
    }
    if (!mounted) return;
    setState(() => _phase = _Phase.done);
    await _tick.forward();
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (mounted) _leave(_outcome.did);
  }

  void _tell(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, _bottom),
      ),
    );

  Future<void> _askWhy() async {
    _begin(_Phase.why, yes: false);
    await Future<void>.delayed(_rises);
    if (mounted && _phase == _Phase.why) _raiseQuestion();
  }

  /// As high as the question needs, with the keyboard too.
  void _raiseQuestion() => WidgetsBinding.instance.addPostFrameCallback((_) {
    final box = _question.currentContext?.findRenderObject() as RenderBox?;
    if (!mounted || box == null || _phase != _Phase.why) return;
    _to = box.size.height / MediaQuery.sizeOf(context).height;
    if (_open.value > .47) _flow(_to, 7);
  });

  /// The same way back: the liquid becomes the slider again.
  Future<void> _backOut() async {
    FocusScope.of(context).unfocus();
    unawaited(
      _level.animateTo(
        _from,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeInOutCubic,
      ),
    );
    await _open.animateBack(0, duration: const Duration(milliseconds: 780));
    _wave.stop();
    if (!mounted) return;
    setState(() => _phase = _Phase.asking);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _slider.currentState?.back(),
    );
  }

  /// The question stays until the PC has taken it, then sinks away before the
  /// card flies home.
  Future<void> _send(String reason) async {
    if (_sending) return;
    final sent = context.uiText(
      'Revisi dikirim ke worker',
      'Changes sent to the worker',
    );
    setState(() {
      _sending = true;
      _error = '';
    });
    final outcome = await _choice!.onReason!(context, reason);
    if (!mounted) return;
    setState(() {
      _sending = false;
      _error = outcome.error;
      if (outcome.ok) _phase = _Phase.sent;
    });
    if (!outcome.ok) return _raiseQuestion();
    FocusScope.of(context).unfocus();
    await _level.animateTo(
      -.04,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOutCubic,
    );
    if (mounted) _leave(sent);
  }

  /// Back into the row, which by now says how it stands on the PC.
  void _leave(String state) {
    setState(() => _item = _item.settled(state));
    Navigator.of(context).pop();
  }

  Future<void> _close() async {
    await _tools.reverse();
    if (mounted) Navigator.of(context).pop();
  }

  Tone get _tone {
    if (_yes) {
      return const Tone(AppColors.done, Color(0xff2f6b50), Color(0xff5c9a7c));
    }
    if (_choice?.onNo != null) {
      return const Tone(AppColors.qa, Color(0xff8a4256), Color(0xffb9788b));
    }
    final light = Theme.of(context).brightness == Brightness.light;
    return Tone(
      AppColors.qa,
      light ? const Color(0xfffbeaee) : const Color(0xff33212a),
      AppColors.qa,
    );
  }

  @override
  Widget build(BuildContext context) {
    var gone = false;
    if (_phase == _Phase.asking) {
      final live = workItems(
        context,
      ).where((i) => i.key == _item.key).firstOrNull;
      // A task of the backlog has no row in the inbox.
      gone = live == null && _item.needsYou;
      if (live != null && live.hasPage) _item = live;
      _choice = gone || live != null && !live.needsYou
          ? null
          : Choice.of(context, _item);
      _acknowledge();
    }
    final scheme = Theme.of(context).colorScheme;
    final pad = MediaQuery.paddingOf(context);
    final asks = _phase == _Phase.why || _phase == _Phase.sent;
    final project = projectName(
      context.watch<TerminalCubit>().state,
      _item.root,
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (popped || _sending) return;
        if (_phase == _Phase.why) unawaited(_backOut());
        if (_phase == _Phase.asking) unawaited(_close());
      },
      child: Scaffold(
        backgroundColor: scheme.surfaceContainerLow,
        resizeToAvoidBottomInset: false,
        body: Stack(
          children: [
            Hero(
              tag: _item.key,
              flightShuttleBuilder: (_, a, _, _, _) => AnimatedBuilder(
                animation: a,
                builder: (context, _) => _flight(context, a.value),
              ),
              child: Material(
                color: scheme.surfaceContainerLow,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: pad.top + _top),
                    Expanded(
                      child: ListView(
                        controller: _scroll,
                        padding: EdgeInsets.zero,
                        children: [
                          WorkHead(_item, page: 1),
                          WorkBody(
                            _item,
                            links: workLinks(context, _item, _files),
                          ),
                        ],
                      ),
                    ),
                    if (_choice != null || gone)
                      SizedBox(height: _bottom + pad.bottom),
                  ],
                ),
              ),
            ),
            if (_phase != _Phase.sent) ...[
              Positioned(
                left: 8,
                right: 20,
                top: pad.top + 2,
                child: FadeTransition(
                  opacity: _tools,
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: context.uiText('Tutup', 'Close'),
                        onPressed: () => unawaited(_close()),
                        icon: const Icon(Icons.close),
                      ),
                      Expanded(
                        child: Text(
                          project,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: rowDetail(context),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 18 + pad.bottom,
                child: FadeTransition(
                  opacity: _tools,
                  child: SlideTransition(
                    position:
                        Tween(begin: const Offset(0, .35), end: Offset.zero)
                            .chain(CurveTween(curve: Curves.easeOutCubic))
                            .animate(_tools),
                    child: _decision(context, gone),
                  ),
                ),
              ),
            ],
            if (_phase != _Phase.asking)
              Positioned.fill(child: _liquid(context, asks)),
          ],
        ),
      ),
    );
  }

  /// Shown in full: the PC may keep the request open for the phone.
  void _acknowledge() {
    final ask = _item.permission;
    if (ask == null || _acknowledged || _choice == null) return;
    _acknowledged = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<TerminalCubit>().acknowledgePermission(ask);
    });
  }

  Widget _decision(BuildContext context, bool gone) {
    final choice = _choice;
    Widget say(String text) => SizedBox(
      height: DecisionSlider.height,
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: rowDetail(context).copyWith(fontSize: 14.5),
        ),
      ),
    );
    if (choice == null) {
      return gone
          ? say(
              context.uiText(
                'Ini sudah dijawab atau berubah di PC.',
                'This was already answered or changed on the PC.',
              ),
            )
          : const SizedBox.shrink();
    }
    if (_phase == _Phase.asking && !Choice.reachable(context, _item)) {
      return say(
        context.uiText(
          'Menunggu koneksi ke PC untuk menjawab.',
          'Waiting for the PC connection to answer.',
        ),
      );
    }
    return DecisionSlider(
      key: _slider,
      no: choice.no,
      yes: choice.yes,
      onNo: () => unawaited(_decide(choice, yes: false)),
      onYes: () => unawaited(_decide(choice, yes: true)),
    );
  }

  Widget _liquid(BuildContext context, bool asks) {
    final size = MediaQuery.sizeOf(context);
    final tone = _tone, choice = _choice!;
    return AnimatedBuilder(
      animation: Listenable.merge([_wave, _open, _level, _tick]),
      builder: (context, question) {
        final gone = _ringGoes.transform(_open.value);
        final spread = _flood.transform(_open.value);
        final way = (_pill.width - _pill.height) / 2;
        final knob = _pill.center + Offset(_yes ? way : -way, 0);
        // Loading comes in at the middle once the liquid has passed it.
        final busy = Curves.easeInOut.transform(
          ((_level.value - .62) / .1).clamp(0.0, 1.0),
        );
        final done = _tick.value;
        final asked = ((_level.value - _from) / (_to - _from)).clamp(0.0, 1.0);
        final paint = CustomPaint(
          painter: LiquidPainter(
            pill: _pill,
            knob: knob,
            spread: spread,
            melt: _melting.transform(_open.value),
            level: _level.value,
            phase: _wave.value * 2 * math.pi,
            start: tone.knob,
            front: tone.front,
            back: tone.back,
            swell: asks ? .42 : 1,
          ),
          foregroundPainter: spread < 1
              ? RingPainter(
                  at: knob,
                  sweep: _yes ? 1 : -1,
                  radius: ui.lerpDouble(ringRadius, knobRadius - 1, gone)!,
                  color: AppColors.ink(
                    context,
                    tone.knob,
                  ).withValues(alpha: 1 - gone),
                  mark: 1,
                  cross: !_yes,
                  ink: markInk.withValues(alpha: 1 - spread),
                )
              : asks
              ? null
              : RingPainter(
                  at: size.center(const Offset(0, -markUp)),
                  sweep: ui.lerpDouble(
                    .28,
                    1,
                    Curves.easeInOut.transform(done),
                  )!,
                  turn: _wave.value * 4 * math.pi,
                  color: Colors.white.withValues(alpha: busy),
                  mark: ((done - .35) / .65).clamp(0, 1),
                  cross: !_yes,
                ),
          child: asks
              ? null
              : Verdict(
                  doing: _yes ? choice.doing : choice.refusing,
                  did: _outcome.did,
                  under: _outcome.under,
                  busy: busy,
                  done: done,
                ),
        );
        if (!asks) return AbsorbPointer(child: paint);
        return Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: _phase == _Phase.why && !_sending
                    ? () => unawaited(_backOut())
                    : null,
                child: ColoredBox(
                  color: Colors.black.withValues(alpha: .45 * asked),
                ),
              ),
            ),
            Positioned.fill(child: IgnorePointer(child: paint)),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Transform.translate(
                offset: Offset(
                  0,
                  size.height * (_to - _level.value).clamp(0, 1),
                ),
                child: Opacity(
                  opacity: ((asked - .5) / .5).clamp(0, 1),
                  child: question,
                ),
              ),
            ),
          ],
        );
      },
      child: asks
          ? ConstrainedBox(
              key: _question,
              constraints: BoxConstraints(
                maxHeight: size.height - MediaQuery.paddingOf(context).top - 12,
              ),
              child: SingleChildScrollView(
                padding: EdgeInsets.only(
                  bottom: math.max(
                    MediaQuery.viewInsetsOf(context).bottom,
                    MediaQuery.paddingOf(context).bottom,
                  ),
                ),
                child: Reasons(
                  title: choice.question,
                  answers: choice.answers,
                  busy: _sending,
                  error: _error,
                  onCancel: () => unawaited(_backOut()),
                  onSend: (reason) => unawaited(_send(reason)),
                ),
              ),
            )
          : null,
    );
  }

  /// What flies between the row ([v] 0) and the page ([v] 1). Once decided,
  /// the full page of liquid shrinks back into its row.
  Widget _flight(BuildContext context, double v) {
    final scheme = Theme.of(context).colorScheme;
    final done = _phase == _Phase.done;
    final base = Color.lerp(
      Theme.of(context).scaffoldBackgroundColor,
      scheme.surfaceContainerLow,
      v,
    )!;
    double after(double from) => ((v - from) / (1 - from)).clamp(0.0, 1.0);
    final hump = math.sin(math.pi * v);
    final scrolled = _scroll.hasClients ? _scroll.offset : 0.0;
    return Material(
      clipBehavior: Clip.antiAlias,
      elevation: 8 * hump,
      color: done ? Color.lerp(base, _tone.front, after(.12)) : base,
      borderRadius: BorderRadius.circular(26 * hump),
      child: Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              child: Opacity(
                opacity: done ? 1 - after(.12) : 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: v * (MediaQuery.paddingOf(context).top + _top),
                    ),
                    Transform.translate(
                      offset: Offset(0, -scrolled * v),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          WorkHead(_item, page: v),
                          Opacity(
                            opacity: after(.45),
                            child: WorkBody(
                              _item,
                              links: workLinks(this.context, _item, _files),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (done)
            Positioned.fill(
              child: Opacity(
                opacity: after(.5),
                child: Verdict(
                  doing: '',
                  did: _outcome.did,
                  under: _outcome.under,
                  ring: true,
                  cross: !_yes,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
