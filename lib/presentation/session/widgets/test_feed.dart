import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/feature_test.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/file_card.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/test_watch.dart';

/// A picture of a run and its width by height.
typedef Shot = (MemoryImage, double);

/// The automatic web tests of one session, followed while they run
/// (`feature_tests_v1`; the PC's docs/mobile/feature-tests.md).
class TestFeed extends ChangeNotifier {
  TestFeed(this.client, this.session, VoidCallback changed) {
    addListener(changed);
    _updates = client.testUpdates.listen((id) {
      if (id.isEmpty || id == session) unawaited(refresh());
    });
    _connection = client.stream
        .map((s) => s.connected && s.capabilities.contains(capability))
        .distinct()
        .listen((ready) {
          if (ready) unawaited(refresh());
        });
    unawaited(refresh());
  }

  static const capability = 'feature_tests_v1';
  static const _keep = 60;

  final TerminalCubit client;
  final String session;
  final runs = <String, FeatureTest>{};
  late final StreamSubscription<String> _updates;
  late final StreamSubscription<bool> _connection;
  final _held = <String, List<(TestScreen, DateTime)>>{};
  final _shots = <String, Shot>{};
  final _loading = <String>{};
  final _missed = <String, int>{};

  /// Runs a tool row named that the PC did not list: asked for once.
  final _asked = <String>{};
  Timer? _next;
  bool _closed = false, _busy = false, _again = false;

  bool get ready =>
      client.state.connected && client.state.capabilities.contains(capability);

  /// All runs, or only [run].
  Future<void> refresh([String run = '']) async {
    if (_closed || !ready) return;
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    var failed = false;
    try {
      final reply = await client.request('uji_runs', {
        'id': session,
        if (run.isNotEmpty) 'run': run,
      });
      if (_closed) return;
      final now = DateTime.now();
      for (final item in objects(reply['items'])) {
        final test = FeatureTest.fromJson(item, now);
        runs[test.id] = test;
        _held[test.id] = holdScreens(_held[test.id] ?? const [], test, now);
      }
      notifyListeners();
    } catch (_) {
      failed = true;
    } finally {
      _busy = false;
      if (!_closed) _plan(failed);
    }
  }

  void _plan(bool failed) {
    _next?.cancel();
    if (_again) {
      _again = false;
      unawaited(refresh());
      return;
    }
    final live = runs.values.where((r) => r.live).toList();
    final open = live.isNotEmpty || runs.values.any((r) => r.waiting);
    if (!open && !failed) return;
    _next = Timer(
      Duration(milliseconds: failed ? 5000 : (live.isEmpty ? 3000 : 1200)),
      () => refresh(live.length == 1 && !failed ? live.single.id : ''),
    );
  }

  /// What each worker of a run sees now, by worker.
  List<TestScreen> screens(String run) => [
    for (final (s, _) in _held[run] ?? const <(TestScreen, DateTime)>[]) s,
  ];

  /// A picture once it is here; asking for it brings it.
  Shot? shot(String run, String file) {
    if (file.isEmpty) return null;
    final key = '$run/$file';
    final known = _shots.remove(key);
    if (known != null) return _shots[key] = known;
    if (_loading.add(key)) unawaited(_load(run, file, key));
    return null;
  }

  Future<void> _load(String run, String file, String key) async {
    try {
      final bytes = BytesBuilder(copy: false);
      int size;
      do {
        final r = await media(run, file, bytes.length);
        size = number(r, 'size');
        final piece = base64Decode(text(r, 'data'));
        if (piece.isEmpty || size > 8 * 1024 * 1024) {
          throw const FormatException();
        }
        bytes.add(piece);
      } while (bytes.length < size);
      final all = bytes.takeBytes();
      _shots[key] = (MemoryImage(all), jpegRatio(all) ?? 1.6);
      while (_shots.length > _keep) {
        _shots.remove(_shots.keys.first);
      }
      if (!_closed) notifyListeners();
    } catch (_) {
      // Drawn again, it is asked for again; one that never comes, not for ever.
      final times = _missed.update(key, (n) => n + 1, ifAbsent: () => 1);
      if (times > 3) return;
      await Future<void>.delayed(const Duration(seconds: 1));
      _loading.remove(key);
      if (!_closed) notifyListeners();
      return;
    }
    _loading.remove(key);
  }

  Future<Json> media(String run, String file, int offset) => client.request(
    'uji_media',
    {'id': session, 'run': run, 'file': file, 'offset': offset},
  );

  Future<void> pause(String run, bool on) =>
      _order('uji_pause', run, {'on': on});
  Future<void> stop(String run) => _order('uji_stop', run);

  /// The id of the new run.
  Future<String> again(String run) async =>
      text(await _order('uji_again', run), 'run');

  Future<Json> _order(String type, String run, [Json more = const {}]) async {
    final reply = await client.request(type, {
      'id': session,
      'run': run,
      ...more,
    });
    await refresh();
    return reply;
  }

  @override
  void dispose() {
    _closed = true;
    _next?.cancel();
    unawaited(_updates.cancel());
    unawaited(_connection.cancel());
    super.dispose();
  }

  static final _started = RegExp(r'^id: ([\w-]+)\s+folder: ', multiLine: true);

  /// The conversation with each run's card in the place of the call that
  /// made it. One whose call is not among [rows] goes last while it is news.
  List<ChatItem> items(List<ChatItem> rows) {
    final left = runs.keys.toSet();
    final out = <ChatItem>[];
    for (final row in rows) {
      final id = row.kind == ChatKind.tool && row.name.contains('uji_fitur')
          ? _started.firstMatch(row.result)?.group(1)
          : null;
      if (id != null && left.remove(id)) {
        out.add(_TestItem(id));
      } else {
        out.add(row);
        if (id != null && !runs.containsKey(id) && _asked.add(id)) {
          scheduleMicrotask(refresh);
        }
      }
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    bool news(String id) {
      final r = runs[id]!;
      return r.live || r.waiting || r.ended + 600000 > now + r.ahead;
    }

    return out..addAll(left.where(news).map(_TestItem.new));
  }

  Widget? card(
    ChatItem item,
    String project,
    FileActions? files,
    ValueChanged<String> draft,
  ) {
    if (item is! _TestItem) return null;
    return TestCard(
      feed: this,
      run: runs[item.id]!,
      open: (context) => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TestWatchPage(
            feed: this,
            id: item.id,
            project: project,
            files: files,
            draft: draft,
          ),
        ),
      ),
    );
  }
}

class _TestItem extends ChatItem {
  _TestItem(this.id) : super(ChatKind.tool, '', name: 'uji_fitur', result: id);
  final String id;
}

class TestCard extends StatelessWidget {
  const TestCard({
    super.key,
    required this.feed,
    required this.run,
    required this.open,
  });
  final TestFeed feed;
  final FeatureTest run;
  final ValueChanged<BuildContext> open;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l = context.interfaceLanguage;
    final now = DateTime.now();
    final screens = feed.screens(run.id).take(4).toList();
    final time = duration(run.seconds(now), l);
    final total = run.steps.length;
    final about = run.waiting
        ? l.text(
            'Menunggu agen menjalankannya',
            'Waiting for the agent to run it',
          )
        : run.live
        ? [
            if (run.paused) run.word(l),
            l.text(
              '${run.done} dari $total selesai',
              '${run.done} of $total done',
            ),
            time,
          ].join(' · ')
        : [
            run.word(l),
            l.text(
              '${run.passed} dari $total lulus',
              '${run.passed} of $total passed',
            ),
            time,
          ].join(' · ');
    final color = run.live
        ? JarwoColors.busy
        : run.state == 'lulus'
        ? JarwoColors.done
        : run.waiting
        ? scheme.outline
        : JarwoColors.qa;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (run.live)
            for (var i = 0; i < screens.length; i += 2)
              Row(
                children: [
                  for (var j = i; j < i + 2 && j < screens.length; j++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: j == i && j + 1 < screens.length ? 1 : 0,
                          bottom: 1,
                        ),
                        child: AspectRatio(
                          aspectRatio: i > 0 && i + 1 == screens.length
                              ? 3.2
                              : 1.6,
                          child: TestShot(feed, run.id, screens[j]),
                        ),
                      ),
                    ),
                ],
              )
          else if (run.poster.isNotEmpty)
            AspectRatio(
              aspectRatio: 1.6,
              child: TestShot.file(feed, run.id, run.poster),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Text(
              run.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Row(
              children: [
                TestDot(color),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    about,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: dimStyle(context),
                  ),
                ),
              ],
            ),
          ),
          if (!run.waiting)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: FilledButton(
                onPressed: () => open(context),
                child: Text(
                  run.live
                      ? l.text('Pantau', 'Watch')
                      : l.text('Lihat hasil', 'View results'),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

TextStyle dimStyle(BuildContext context) => TextStyle(
  fontSize: 13,
  fontWeight: FontWeight.w400,
  color: Theme.of(context).colorScheme.onSurfaceVariant,
);

class TestDot extends StatelessWidget {
  const TestDot(this.color, {super.key});
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

/// A worker's screen. The last picture stays until the next one is here.
class TestShot extends StatefulWidget {
  TestShot(this.feed, this.run, TestScreen screen, {this.fit = BoxFit.cover})
    : file = screen.file,
      super(key: ValueKey('$run/w${screen.worker}'));
  TestShot.file(this.feed, this.run, this.file, {this.fit = BoxFit.cover})
    : super(key: ValueKey('$run/$file'));

  final TestFeed feed;
  final String run, file;
  final BoxFit fit;
  @override
  State<TestShot> createState() => _TestShotState();
}

class _TestShotState extends State<TestShot> {
  MemoryImage? _last;

  @override
  Widget build(BuildContext context) {
    _last = widget.feed.shot(widget.run, widget.file)?.$1 ?? _last;
    final image = _last;
    if (image == null) {
      return ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const SizedBox.expand(),
      );
    }
    return Image(
      image: image,
      fit: widget.fit,
      alignment: widget.fit == BoxFit.cover
          ? Alignment.topCenter
          : Alignment.center,
      width: double.infinity,
      height: double.infinity,
      gaplessPlayback: true,
      filterQuality: FilterQuality.medium,
      errorBuilder: (_, _, _) => const SizedBox.expand(),
    );
  }
}
