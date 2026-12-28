import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/feature_test.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/file_card.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/test_card.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';

/// A picture of a run and its width by height.
typedef Shot = (MemoryImage, double);

/// The automatic web tests of one session, followed while they run
/// (`feature_tests_v1`; the PC's docs/mobile/feature-tests.md), or every test
/// of a workspace (`tests_list_v1`; docs/mobile/tests-list.md there).
class TestFeed extends ChangeNotifier {
  TestFeed(this.client, this.session, VoidCallback changed) : root = '' {
    addListener(changed);
    _start();
  }

  TestFeed.workspace(this.client, this.root) : session = '' {
    _others = [
      client.qaUpdates.listen((_) => _soon()),
      client.pipelineEvents.listen((_) => _soon()),
    ];
    _start();
  }

  void _start() {
    _updates = client.testUpdates.listen((id) {
      if (whole ? _watching : id.isEmpty || id == session) {
        unawaited(refresh());
      }
    });
    _connection = client.stream
        .map((s) => s.connected && s.capabilities.contains(capability))
        .distinct()
        .listen((ready) {
          if (ready) unawaited(refresh());
        });
    unawaited(refresh());
  }

  static const chatCapability = 'feature_tests_v1';
  static const listCapability = 'tests_list_v1';
  static const _keep = 60;

  final TerminalCubit client;
  final String session, root;
  bool get whole => root.isNotEmpty;
  String get capability => whole ? listCapability : chatCapability;
  Json get _about => whole ? {'root': root} : {'id': session};

  /// Of a workspace: tests that chats started, and tasks tested in a VM.
  var chat = const <Json>[], cards = const <Json>[];

  /// The first answer is here.
  bool loaded = false;
  bool get empty => runs.isEmpty && chat.isEmpty && cards.isEmpty;
  Object? error;
  final runs = <String, FeatureTest>{};
  late final StreamSubscription<String> _updates;
  late final StreamSubscription<bool> _connection;
  List<StreamSubscription<Json>> _others = const [];
  Timer? _news;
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

  /// Nobody looks: live runs are not asked for until someone does again.
  bool get watching => _watching;
  bool _watching = true;
  set watching(bool on) {
    if (on == _watching) return;
    _watching = on;
    if (on) {
      unawaited(refresh());
    } else {
      _next?.cancel();
    }
  }

  void _soon() {
    if (!_watching) return;
    _news?.cancel();
    _news = Timer(const Duration(milliseconds: 500), refresh);
  }

  /// All runs, or only [run].
  Future<void> refresh([String run = '']) => _refresh([if (run != '') run]);

  Future<void> _refresh(List<String> only) async {
    if (_closed || !ready) return;
    if (_busy) {
      _again = true;
      return;
    }
    _busy = true;
    var failed = false;
    try {
      for (final run in only.isEmpty ? const [''] : only) {
        final reply = await client.request('uji_runs', {
          ..._about,
          if (run.isNotEmpty) 'run': run,
        });
        if (_closed) return;
        _take(reply, all: run.isEmpty);
      }
      loaded = true;
      error = null;
      notifyListeners();
    } catch (e) {
      failed = true;
      if (whole && !_closed) {
        error = e;
        notifyListeners();
      }
    } finally {
      _busy = false;
      if (!_closed) _plan(failed);
    }
  }

  void _take(Json reply, {required bool all}) {
    final now = DateTime.now();
    final listed = <String>{};
    for (final item in objects(reply['items'])) {
      final test = FeatureTest.fromJson(item, now);
      listed.add(test.id);
      // The whole of one that ended says more than its line in the list.
      final known = runs[test.id];
      if (test.brief && known != null && !known.brief && known.ended > 0) {
        continue;
      }
      runs[test.id] = test;
      _held[test.id] = holdScreens(_held[test.id] ?? const [], test, now);
    }
    if (whole && all) {
      runs.removeWhere((id, _) => !listed.contains(id));
      chat = objects(reply['chat']);
      cards = objects(reply['cards']);
    }
  }

  void _plan(bool failed) {
    _next?.cancel();
    if (!_watching) return;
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
      () => _refresh([
        if (!failed && (whole || live.length == 1))
          for (final r in live) r.id,
      ]),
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
    {..._about, 'run': run, 'file': file, 'offset': offset},
  );

  Future<void> pause(String run, bool on) =>
      _order('uji_pause', run, {'on': on});
  Future<void> stop(String run) => _order('uji_stop', run);

  /// The report as one file on the PC.
  Future<Json> report(String run) =>
      client.request('uji_report', {..._about, 'run': run});

  /// The id of the new run.
  Future<String> again(String run) async =>
      text(await _order('uji_again', run), 'run');

  Future<Json> _order(String type, String run, [Json more = const {}]) async {
    final reply = await client.request(type, {..._about, 'run': run, ...more});
    await refresh();
    return reply;
  }

  @override
  void dispose() {
    _closed = true;
    _next?.cancel();
    _news?.cancel();
    for (final s in _others) {
      unawaited(s.cancel());
    }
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
      open: (context) => context.router.push(
        TestWatchRoute(
          feed: this,
          id: item.id,
          project: project,
          files: files,
          draft: draft,
        ),
      ),
    );
  }
}

class _TestItem extends ChatItem {
  _TestItem(this.id) : super(ChatKind.tool, '', name: 'uji_fitur', result: id);
  final String id;
}
