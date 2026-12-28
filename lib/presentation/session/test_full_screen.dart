import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/feature_test.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/test_card.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/test_feed.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/test_pause.dart';

const _onBlack = Color(0xffa9a9b2);

/// Only one worker's screen, over the whole phone: turned sideways for a page
/// at a computer's size, upright for one at a phone's. A swipe goes to the
/// next worker. Leaving answers with the worker looked at last.
@RoutePage()
class TestFullScreen extends StatefulWidget {
  const TestFullScreen({
    super.key,
    required this.feed,
    required this.id,
    required this.worker,
    required this.pause,
  });
  final TestFeed feed;
  final String id;
  final int worker;
  final ValueChanged<bool> pause;
  @override
  State<TestFullScreen> createState() => _TestFullScreenState();
}

class _TestFullScreenState extends State<TestFullScreen> {
  late int _worker = widget.worker;
  bool? _tall;
  bool _left = false;

  @override
  void initState() {
    super.initState();
    unawaited(
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
    );
    widget.feed.addListener(_changed);
    _turn();
  }

  @override
  void dispose() {
    widget.feed.removeListener(_changed);
    unawaited(SystemChrome.setPreferredOrientations(const []));
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    super.dispose();
  }

  List<TestScreen> get _screens => widget.feed.screens(widget.id);

  void _changed() {
    if (!mounted || _left) return;
    final screens = _screens;
    if (screens.isEmpty) return _leave();
    // Its worker is done: on to one that still works.
    if (!screens.any((s) => s.worker == _worker)) {
      _worker = screens.first.worker;
    }
    _turn();
    setState(() {});
  }

  void _leave() {
    if (_left) return;
    _left = true;
    context.router.pop(_worker);
  }

  /// The phone turns the way the page is shaped.
  void _turn() {
    final one = _screens.where((s) => s.worker == _worker).firstOrNull;
    final ratio = one == null
        ? null
        : widget.feed.shot(widget.id, one.file)?.$2;
    if (ratio == null || ratio < 1 == _tall) return;
    _tall = ratio < 1;
    unawaited(
      SystemChrome.setPreferredOrientations(
        ratio < 1
            ? const [DeviceOrientation.portraitUp]
            : const [
                DeviceOrientation.landscapeLeft,
                DeviceOrientation.landscapeRight,
              ],
      ),
    );
  }

  void _show(int worker) {
    setState(() => _worker = worker);
    _turn();
  }

  void _swipe(DragEndDetails d) {
    final v = d.primaryVelocity ?? 0;
    if (v.abs() < 200) return;
    final screens = _screens;
    final at = screens.indexWhere((s) => s.worker == _worker);
    final next = at + (v < 0 ? 1 : -1);
    if (at >= 0 && next >= 0 && next < screens.length) {
      _show(screens[next].worker);
    }
  }

  @override
  Widget build(BuildContext context) {
    final run = widget.feed.runs[widget.id];
    final screens = _screens;
    final one =
        screens.where((s) => s.worker == _worker).firstOrNull ??
        screens.firstOrNull;
    if (run == null || one == null) {
      return const Scaffold(backgroundColor: Colors.black);
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _leave();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragEnd: _swipe,
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, room) => room.maxWidth > room.maxHeight
                  ? _beside(context, room, run, one, screens)
                  : _above(context, one, screens),
            ),
          ),
        ),
      ),
    );
  }

  Widget _exit(BuildContext context) => IconButton(
    tooltip: context.uiText('Keluar dari layar penuh', 'Leave full screen'),
    onPressed: _leave,
    icon: const Icon(Icons.fullscreen_exit, color: Colors.white),
  );

  Text _name(TestScreen s, int lines) => Text(
    s.name,
    maxLines: lines,
    overflow: TextOverflow.ellipsis,
    style: const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: Colors.white,
    ),
  );

  Widget _beside(
    BuildContext context,
    BoxConstraints room,
    FeatureTest run,
    TestScreen one,
    List<TestScreen> screens,
  ) {
    final l = context.interfaceLanguage;
    final ratio = widget.feed.shot(run.id, one.file)?.$2 ?? 1.6;
    // The names keep room, however wide the page is.
    final width = (room.maxHeight * ratio).clamp(0.0, room.maxWidth - 190);
    return Row(
      children: [
        SizedBox(
          width: width,
          child: TestShot(widget.feed, run.id, one, fit: BoxFit.contain),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: _name(one, 2)),
                    _exit(context),
                  ],
                ),
                Text(
                  one.act.say(l),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    height: 1.35,
                    color: _onBlack,
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView(
                    reverse: true,
                    padding: EdgeInsets.zero,
                    children: [
                      for (final s in screens.reversed)
                        if (s.worker != one.worker)
                          Semantics(
                            button: true,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => _show(s.worker),
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: SizedBox(
                                        width: 78,
                                        height: 49,
                                        child: TestShot(widget.feed, run.id, s),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        s.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          height: 1.25,
                                          color: Color(0xffd5d5db),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        run.paused
                            ? run.word(l)
                            : duration(run.seconds(DateTime.now()), l),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: _onBlack),
                      ),
                    ),
                    TestPause(run.paused, run.live ? widget.pause : null),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _above(
    BuildContext context,
    TestScreen one,
    List<TestScreen> screens,
  ) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _name(one, 1),
                  Text(
                    one.act.say(context.interfaceLanguage),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, color: _onBlack),
                  ),
                ],
              ),
            ),
            _exit(context),
          ],
        ),
      ),
      Expanded(
        child: TestShot(widget.feed, widget.id, one, fit: BoxFit.contain),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (final s in screens)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: s.worker == one.worker ? 20 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: s.worker == one.worker
                      ? Colors.white
                      : const Color(0xff55555e),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
      ),
    ],
  );
}
