import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/feature_test.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/shared_file.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/file_card.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/qa_media.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/test_card.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/test_feed.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/test_pause.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

const _strong = TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600);

/// An automatic test: all screens, one of them with the others below, or what
/// came out once it ended.
@RoutePage()
class TestWatchScreen extends StatefulWidget {
  const TestWatchScreen({
    super.key,
    required this.feed,
    required this.id,
    required this.project,
    required this.files,
    required this.draft,
  });
  final TestFeed feed;
  final String id, project;
  final FileActions? files;

  /// Null: the chat that asked for this test is gone.
  final ValueChanged<String>? draft;

  @override
  State<TestWatchScreen> createState() => _TestWatchScreenState();
}

class _TestWatchScreenState extends State<TestWatchScreen> {
  /// The worker looked at alone; null: all of them.
  int? _worker;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.feed.whole) unawaited(widget.feed.refresh(widget.id));
  }

  Future<void> _do(Future<void> Function() work) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await work();
    } on Object catch (error) {
      if (mounted) showFailure(context, error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.feed,
    builder: (context, _) {
      final run = widget.feed.runs[widget.id];
      if (run == null) return const Scaffold();
      if (!run.live && !run.waiting) return _result(context, run);
      if (!run.auto) return _script(context, run);
      final screens = widget.feed.screens(run.id);
      final one = screens.where((s) => s.worker == _worker).firstOrNull;
      return PopScope(
        canPop: one == null,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) setState(() => _worker = null);
        },
        child: Scaffold(
          appBar: one == null
              ? _bar(context, run.title, widget.project)
              : _bar(context, one.name, run.title),
          body: screens.isEmpty
              ? _nothing(context, run)
              : one == null
              ? _all(context, run, screens)
              : _focus(context, run, one, screens),
          bottomNavigationBar: _controls(context, run, screens.length),
        ),
      );
    },
  );

  AppBar _bar(
    BuildContext context,
    String title,
    String under, {
    List<Widget> actions = const [],
  }) => AppBar(
    titleSpacing: 0,
    title: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(
          widget.feed.client.state.connected
              ? under
              : context.uiText('Terputus dari PC', 'Not connected to the PC'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: dimStyle(context),
        ),
      ],
    ),
    actions: [...actions, const SizedBox(width: 4)],
  );

  /// A script or a test by hand: its last picture and what it told so far.
  Widget _script(BuildContext context, FeatureTest run) => Scaffold(
    appBar: _bar(context, run.title, widget.project),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
      children: [
        if (run.poster.isNotEmpty)
          _Card(
            children: [
              AspectRatio(
                aspectRatio: 1.6,
                child: TestShot.file(widget.feed, run.id, run.poster),
              ),
            ],
          )
        else
          const LinearProgressIndicator(),
        const SizedBox(height: 12),
        for (final s in run.steps) _tested(context, run, s),
      ],
    ),
    bottomNavigationBar: _controls(context, run, 0),
  );

  Widget _nothing(BuildContext context, FeatureTest run) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 18),
          Text(
            run.waiting
                ? context.uiText(
                    'Menunggu agen menjalankannya',
                    'Waiting for the agent to run it',
                  )
                : run.repeating
                ? context.uiText(
                    'Mengulang yang gagal dengan data baru',
                    'Trying what failed again with new data',
                  )
                : context.uiText('Membuka browser', 'Opening the browser'),
            textAlign: TextAlign.center,
            style: dimStyle(context).copyWith(fontSize: 15),
          ),
        ],
      ),
    ),
  );

  Widget _all(
    BuildContext context,
    FeatureTest run,
    List<TestScreen> screens,
  ) => LayoutBuilder(
    builder: (context, room) {
      // A tablet, or a phone on its side, has room for two beside each other.
      final wide = room.maxWidth >= 640;
      final cards = [
        for (final s in screens)
          _Screen(
            widget.feed,
            run.id,
            s,
            onTap: () => setState(() => _worker = s.worker),
          ),
      ];
      return ListView(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        children: [
          for (var i = 0; i < cards.length; i += wide ? 2 : 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 12,
                      children: [
                        Expanded(child: cards[i]),
                        Expanded(
                          child: i + 1 < cards.length
                              ? cards[i + 1]
                              : const SizedBox(),
                        ),
                      ],
                    )
                  : cards[i],
            ),
        ],
      );
    },
  );

  Widget _focus(
    BuildContext context,
    FeatureTest run,
    TestScreen one,
    List<TestScreen> screens,
  ) {
    final l = context.interfaceLanguage;
    final others = screens.where((s) => s.worker != one.worker).toList();
    final ratio = widget.feed.shot(run.id, one.file)?.$2 ?? 1.6;
    final room = MediaQuery.sizeOf(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      children: [
        Stack(
          children: [
            Container(
              clipBehavior: Clip.antiAlias,
              foregroundDecoration: BoxDecoration(
                border: Border.all(color: AppColors.busy, width: 2),
                borderRadius: BorderRadius.circular(16),
              ),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(16),
              ),
              // A page at a phone's size shows whole, beside black.
              height: (room.width - 24) / ratio > room.height * .55
                  ? room.height * .55
                  : (room.width - 24) / ratio,
              child: TestShot(widget.feed, run.id, one, fit: BoxFit.contain),
            ),
            Positioned(
              right: 8,
              bottom: 8,
              child: IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black87,
                  foregroundColor: Colors.white,
                ),
                tooltip: l.text('Layar penuh', 'Full screen'),
                onPressed: () => unawaited(_full(run, one)),
                icon: const Icon(Icons.fullscreen, size: 26),
              ),
            ),
          ],
        ),
        if (others.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              for (final s in others)
                Expanded(
                  child: _Screen(
                    widget.feed,
                    run.id,
                    s,
                    small: true,
                    onTap: () => setState(() => _worker = s.worker),
                  ),
                ),
              // One small screen stays small.
              for (var i = others.length; i < 3; i++)
                const Expanded(child: SizedBox()),
            ],
          ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 4),
          child: Column(
            children: [
              _step(context, one.act.say(l), l.text('sekarang', 'now'), true),
              // The last of the trail is what it does now, until it is judged.
              for (final (act, at)
                  in one.trail.reversed
                      .skip(one.act.kind == 'periksa' ? 0 : 1)
                      .take(8))
                _step(context, act.say(l), testClock(at), false),
            ],
          ),
        ),
      ],
    );
  }

  Widget _step(BuildContext context, String what, String when, bool now) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            SizedBox(
              width: 22,
              child: now
                  ? const Center(child: TestDot(AppColors.busy))
                  : const Icon(Icons.check, size: 18, color: AppColors.done),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                what,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: now ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(when, style: dimStyle(context)),
          ],
        ),
      );

  Future<void> _full(FeatureTest run, TestScreen one) async {
    final worker = await context.router.push<int>(
      TestFullRoute(
        feed: widget.feed,
        id: run.id,
        worker: one.worker,
        pause: (on) => _do(() => widget.feed.pause(run.id, on)),
      ),
    );
    if (mounted && worker != null) setState(() => _worker = worker);
  }

  Widget _controls(BuildContext context, FeatureTest run, int screens) {
    final l = context.interfaceLanguage;
    final scheme = Theme.of(context).colorScheme;
    final total = run.total;
    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: scheme.outlineVariant)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l.text(
                      '${run.done}/$total selesai',
                      '${run.done}/$total done',
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _strong,
                  ),
                  Text(
                    [
                      if (run.paused)
                        run.word(l)
                      else if (screens > 0)
                        l.text(
                          '$screens layar',
                          screens == 1 ? '1 screen' : '$screens screens',
                        ),
                      duration(run.seconds(DateTime.now()), l),
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: dimStyle(context),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (run.auto)
              TestPause(
                run.paused,
                _busy || !run.live
                    ? null
                    : (on) => _do(() => widget.feed.pause(run.id, on)),
              ),
            const SizedBox(width: 8),
            OutlinedButton(
              onPressed: _busy
                  ? null
                  : () => _do(() => widget.feed.stop(run.id)),
              child: Text(l.text('Hentikan', 'Stop')),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------ once it ended

  Future<void> _report(FeatureTest run, FileActions files) => _do(() async {
    final reply = await widget.feed.report(run.id);
    final j = reply['file'];
    if (j is! Json) throw const FormatException();
    final file = SharedFile(
      text(j, 'path'),
      text(j, 'name'),
      size: number(j, 'size'),
    );
    if (await files.transfers.download(files.session, file) == null) {
      final error = files.transfers.state(file).error;
      if (error != null) throw error;
      return;
    }
    if (mounted) await files.open(context, file);
  });

  Future<void> _again(FeatureTest run) => _do(() async {
    final next = await widget.feed.again(run.id);
    if (!mounted || next.isEmpty) return;
    unawaited(
      context.router.replace(
        TestWatchRoute(
          feed: widget.feed,
          id: next,
          project: widget.project,
          files: widget.files,
          draft: widget.draft,
        ),
      ),
    );
  });

  void _send(FeatureTest run) {
    final l = context.interfaceLanguage;
    String line(String name, String said) => '$name: ${engineSays(said, l)}';
    widget.draft?.call(
      [
        '${l.text('Temuan uji otomatis', 'Automatic test findings')} · ${run.title}',
        for (final d in run.defects)
          [
            '- ${d.title}',
            line(l.text('Seharusnya', 'Expected'), d.expected),
            line(l.text('Terlihat', 'Seen'), d.seen),
          ].join('\n  '),
        if (run.defects.isEmpty)
          for (final s in run.steps)
            if (s.kind != StepKind.pass) '- ${line(s.name, s.detail)}',
        '${l.text('Laporan', 'Report')}: .jarwo/uji/${run.id}/laporan.md',
      ].join('\n'),
    );
    context.router.pop();
  }

  Widget _result(BuildContext context, FeatureTest run) {
    final l = context.interfaceLanguage;
    final scheme = Theme.of(context).colorScheme;
    final files = widget.files;
    final passed = run.total > 0 && run.passed == run.total;
    int rank(StepKind k) => switch (k) {
      StepKind.fail => 0,
      StepKind.pass => 1,
      _ => 2,
    };
    final steps = [
      for (final want in const [0, 1, 2])
        ...run.steps.where((s) => rank(s.kind) == want),
    ];
    return Scaffold(
      appBar: _bar(
        context,
        run.title,
        '${run.word(l)} · ${duration(run.seconds(DateTime.now()), l)}',
        actions: [
          if (run.report && files != null)
            IconButton(
              tooltip: l.text('Laporan', 'Report'),
              onPressed: _busy ? null : () => _report(run, files),
              icon: const Icon(Icons.description_outlined),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
        children: [
          if (run.poster.isNotEmpty ||
              run.video.isNotEmpty ||
              run.defects.isNotEmpty)
            _Card(
              children: [
                if (run.poster.isNotEmpty || run.video.isNotEmpty)
                  _evidence(context, run),
                if (run.defects.isNotEmpty) _defect(context, run.defects.first),
              ],
            ),
          for (final d in run.defects.skip(1))
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: _Card(children: [_defect(context, d)]),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 20, 4, 4),
            child: Text(
              l.text(
                '${run.passed} dari ${run.total} lulus',
                '${run.passed} of ${run.total} passed',
              ),
              style: _strong,
            ),
          ),
          if (run.brief)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          for (final s in steps) _tested(context, run, s),
        ],
      ),
      bottomNavigationBar: !run.auto && (passed || widget.draft == null)
          ? null
          : SafeArea(
              top: false,
              child: Container(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: scheme.outlineVariant)),
                ),
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                child: Row(
                  spacing: 10,
                  children: [
                    if (run.auto)
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _busy ? null : () => _again(run),
                          child: Text(
                            l.text('Ulangi uji', 'Run again'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    if (!passed && widget.draft != null)
                      Expanded(
                        child: FilledButton(
                          onPressed: () => _send(run),
                          child: Text(
                            l.text('Kirim ke chat', 'Send to chat'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _tested(BuildContext context, FeatureTest run, TestStep s) {
    final l = context.interfaceLanguage;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            switch (s.kind) {
              StepKind.pass => Icons.check_circle_outline,
              StepKind.fail => Icons.highlight_off,
              StepKind.blocked => Icons.block,
              StepKind.now || StepKind.wait => Icons.radio_button_unchecked,
              _ => Icons.help_outline,
            },
            size: 20,
            color: switch (s.kind) {
              StepKind.pass => AppColors.done,
              StepKind.fail => AppColors.qa,
              _ => scheme.onSurfaceVariant,
            },
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.name, style: const TextStyle(fontSize: 15)),
                if (_why(run, s, l) case final why when why.isNotEmpty)
                  Text(why, style: dimStyle(context)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Why a scenario has no answer; a defect says it itself.
  String _why(FeatureTest run, TestStep s, InterfaceLanguage l) =>
      switch (s.kind) {
        StepKind.fail when !run.auto => s.detail,
        StepKind.pass || StepKind.fail => '',
        StepKind.now || StepKind.wait => l.text('tidak dijalankan', 'not run'),
        StepKind.inconclusive => [
          l.text('tidak pasti', 'inconclusive'),
          if (s.detail.isNotEmpty) engineSays(s.detail, l),
        ].join(', '),
        _ => engineSays(s.detail, l),
      };

  Widget _evidence(BuildContext context, FeatureTest run) {
    final shot = widget.feed.shot(run.id, run.poster);
    if (run.video.isEmpty) {
      return AspectRatio(
        aspectRatio: 1.6,
        child: TestShot.file(widget.feed, run.id, run.poster),
      );
    }
    return QaMedia(
      key: ValueKey(run.id),
      live: false,
      times: const [],
      poster: shot?.$1,
      square: true,
      fetch: (offset) => widget.feed.media(run.id, run.video, offset),
    );
  }

  Widget _defect(BuildContext context, TestDefect d) {
    final l = context.interfaceLanguage;
    Widget fact(String name, String said, [Color? color]) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: MediaQuery.textScalerOf(context).scale(92),
            child: Text(name, style: dimStyle(context).copyWith(fontSize: 14)),
          ),
          Expanded(
            child: Text(said, style: TextStyle(fontSize: 14.5, color: color)),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            d.title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          fact(l.text('Seharusnya', 'Expected'), engineSays(d.expected, l)),
          fact(l.text('Terlihat', 'Seen'), engineSays(d.seen, l), AppColors.qa),
          if (d.again case final again?)
            fact(
              l.text('Diulang', 'Repeated'),
              again
                  ? l.text(
                      'terjadi lagi dengan data baru',
                      'happened again with new data',
                    )
                  : l.text(
                      'tidak terjadi lagi dengan data baru',
                      'did not happen again with new data',
                    ),
            ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    final scheme = Theme.of(context).colorScheme;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}

/// One worker's screen with its scenario; what it does stands beside that.
class _Screen extends StatelessWidget {
  const _Screen(
    this.feed,
    this.run,
    this.screen, {
    required this.onTap,
    this.small = false,
  });
  final TestFeed feed;
  final String run;
  final TestScreen screen;
  final VoidCallback onTap;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final round = BorderRadius.circular(small ? 12 : 16);
    return Semantics(
      button: true,
      label: screen.name,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          clipBehavior: Clip.antiAlias,
          foregroundDecoration: BoxDecoration(
            border: Border.all(color: scheme.outlineVariant),
            borderRadius: round,
          ),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: round,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(aspectRatio: 1.6, child: TestShot(feed, run, screen)),
              Padding(
                padding: small
                    ? const EdgeInsets.fromLTRB(8, 6, 8, 7)
                    : const EdgeInsets.fromLTRB(14, 10, 14, 11),
                child: small
                    ? SizedBox(
                        height:
                            MediaQuery.textScalerOf(context).scale(12) * 2.5,
                        child: Text(
                          screen.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.25,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    : Row(
                        children: [
                          const TestDot(AppColors.busy),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              screen.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: _strong,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              screen.act.say(context.interfaceLanguage),
                              maxLines: 1,
                              textAlign: TextAlign.end,
                              overflow: TextOverflow.ellipsis,
                              style: dimStyle(context),
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
