import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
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

/// Where the page stands: the slider waits, the PC carries the answer out, it
/// is done, a reason is asked for, or the reason was sent.
enum _Phase { asking, pouring, done, why }

/// The bar above the text and the slider's room below it.
const _top = 52.0, _bottom = 98.0;

/// One item of the inbox, grown out of its row. A slider decides it: the
/// colour covers the page while the PC does the work, and goes back down when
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

  /// The colour from the bottom edge to the top: 0 to 100% of the screen.
  late final _cover = _controller(700);
  static const _rise = Curves.easeInOutCubic;
  late final _spin = _controller(1900);
  late final _tick = _controller(520);

  /// The question under a no, from below like any sheet.
  late final _sheet = _controller(300);

  /// The slider and the close button: in once the card has landed, out before
  /// it leaves.
  late final _tools = _controller(240);

  final _slider = GlobalKey<DecisionSliderState>();
  final _scroll = ScrollController();
  Animation<double>? _route;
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
  }

  void _landed(AnimationStatus s) {
    if (s == AnimationStatus.completed && mounted) unawaited(_tools.forward());
  }

  @override
  void dispose() {
    _route?.removeStatusListener(_landed);
    for (final c in [_cover, _spin, _tick, _sheet, _tools]) {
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

  Future<void> _decide(Choice choice, {required bool yes}) async {
    final ask = _item.permission;
    if (yes && ask != null && !await confirmRisky(context, ask.command)) {
      _slider.currentState?.back();
      return;
    }
    if (!mounted) return;
    if (!yes && choice.onNo == null) {
      setState(() {
        _phase = _Phase.why;
        _error = '';
        _yes = false;
      });
      unawaited(_sheet.forward(from: 0));
      return;
    }
    _yes = yes;
    await _submit((yes ? choice.onYes : choice.onNo!)(context));
  }

  Future<void> _submit(Future<Outcome> answer, {bool revision = false}) async {
    FocusScope.of(context).unfocus();
    final sent = context.uiText(
      'Revisi dikirim ke worker',
      'Changes sent to the worker',
    );
    setState(() {
      _sending = true;
      _error = '';
      if (!revision) _phase = _Phase.pouring;
    });
    _tick.value = 0;
    unawaited(_spin.repeat());
    final (outcome, _) = await (
      answer,
      _cover
          .forward(from: 0)
          .then((_) => Future<void>.delayed(const Duration(milliseconds: 320))),
    ).wait;
    if (!mounted) return;
    if (!outcome.ok) {
      await _cover.reverse();
      if (!mounted) return;
      _spin.stop();
      setState(() {
        _sending = false;
        _error = outcome.error;
      });
      if (!revision) {
        await _backOut();
        if (mounted) _tell(outcome.error);
      }
      return;
    }
    setState(() {
      _outcome = revision
          ? Outcome(
              context.uiText('Revisi dikirim', 'Changes sent'),
              context.uiText(
                'Worker mengerjakan ulang',
                'The worker goes on with it',
              ),
            )
          : outcome;
      _phase = _Phase.done;
    });
    await _tick.forward();
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (mounted) _leave(revision ? sent : outcome.did);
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

  Future<void> _backOut() async {
    if (_sending) return;
    FocusScope.of(context).unfocus();
    await _sheet.reverse();
    if (!mounted) return;
    setState(() => _phase = _Phase.asking);
    _slider.currentState?.back();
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

  Color get _decisionColor =>
      _yes ? const Color(0xff2f6b50) : const Color(0xff8a4256);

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
    final asks = _phase == _Phase.why;
    final project = projectName(
      context.watch<TerminalCubit>().state,
      _item.root,
    );
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (popped || _sending) return;
        if (_phase == _Phase.why) {
          unawaited(_backOut());
        } else if (_phase == _Phase.asking) {
          unawaited(_close());
        }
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
            ...[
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
              Positioned.fill(child: _decisionOverlay(context, asks)),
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

  Widget _decisionOverlay(BuildContext context, bool asks) {
    final choice = _choice!;
    final slide = _sheet.drive(CurveTween(curve: Curves.easeOutCubic));
    return Stack(
      fit: StackFit.expand,
      children: [
        if (asks) ...[
          FadeTransition(
            opacity: slide,
            child: ModalBarrier(
              color: Colors.black54,
              dismissible: !_sending,
              onDismiss: () => unawaited(_backOut()),
            ),
          ),
          Container(
            alignment: Alignment.bottomCenter,
            padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
            child: SlideTransition(
              position: slide.drive(
                Tween(begin: const Offset(0, 1), end: Offset.zero),
              ),
              child: Material(
                color: Reasons.ground(context),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(26),
                ),
                child: SafeArea(
                  top: false,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.viewInsetsOf(context).bottom,
                    ),
                    child: Reasons(
                      title: choice.question,
                      answers: choice.answers,
                      busy: _sending,
                      error: _error,
                      onCancel: () => unawaited(_backOut()),
                      onSend: (reason) {
                        if (_sending) return;
                        unawaited(
                          _submit(
                            choice.onReason!(context, reason),
                            revision: true,
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
        if (_sending)
          AbsorbPointer(
            child: AnimatedBuilder(
              animation: Listenable.merge([_cover, _spin, _tick]),
              builder: (context, _) => _covered(
                context,
                asks || _choice?.onReason != null && !_yes
                    ? context.uiText('Mengirim revisi', 'Sending the changes')
                    : _yes
                    ? choice.doing
                    : choice.refusing,
              ),
            ),
          ),
      ],
    );
  }

  /// One movement from the bottom edge to the top. What the PC is doing, and
  /// what came of it, stands in the middle once the colour is there.
  Widget _covered(BuildContext context, String doing) {
    final level = _rise.transform(_cover.value);
    final shown = ((level - .75) / .25).clamp(0.0, 1.0);
    final done = _tick.value;
    final closed = Curves.easeInOut.transform(done);
    return CustomPaint(
      key: const Key('decisionCover'),
      painter: RisePainter(
        level: level,
        phase: _spin.value * 2 * math.pi,
        front: _decisionColor,
        back: Color.lerp(_decisionColor, Colors.white, .26)!,
      ),
      foregroundPainter: RingPainter(
        at: MediaQuery.sizeOf(context).center(const Offset(0, -markUp)),
        sweep: ui.lerpDouble(.28, 1, closed)!,
        turn: _spin.value * 4 * math.pi,
        color: Colors.white.withValues(alpha: shown),
        mark: ((done - .35) / .65).clamp(0, 1),
        cross: !_yes,
      ),
      child: Verdict(
        doing: doing,
        did: _outcome.did,
        under: _outcome.under,
        busy: shown,
        done: done,
      ),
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
      color: done ? Color.lerp(base, _decisionColor, after(.12)) : base,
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
