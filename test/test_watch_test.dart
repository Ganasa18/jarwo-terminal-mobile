import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/feature_test.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/test_full_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/session/test_watch_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/test_card.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/test_feed.dart';

const _wide =
    '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDACgcHiMeGSgjISMtKygwPGRBPDc3PHtYXUlkkYCZ'
    'lo+AjIqgtObDoKrarYqMyP/L2u71////m8H////6/+b9//j/wAALCABkAKABAREA/8QAGAAB'
    'AAMBAAAAAAAAAAAAAAAAAAEEBQL/xAAgEAEAAgEEAgMAAAAAAAAAAAAAAQIDFVKR0RExNHKx'
    '/9oACAEBAAA/ANYAAAAAAGCA28Hx8f0j8dgAAAAqadh3X5jo07DuvzHRp2HdfmOjTsO6/MdL'
    'VKxSlax6rHhIAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
    'AAAAAAAAAAD/2Q==';
const _tall =
    '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDACgcHiMeGSgjISMtKygwPGRBPDc3PHtYXUlkkYCZ'
    'lo+AjIqgtObDoKrarYqMyP/L2u71////m8H////6/+b9//j/wAALCACpAE4BAREA/8QAGAAB'
    'AAMBAAAAAAAAAAAAAAAAAAEEBQL/xAAgEAEAAgEEAgMAAAAAAAAAAAAAAQIDFVKR0RExNHKx'
    '/9oACAEBAAA/ANYAAAYIDbwfHx/SPx2AKmnYd1+Y6NOw7r8x0adh3X5jo07DuvzHS1SsUpWs'
    'eqx4SAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAP/Z';

class _Store extends Fake implements CredentialRepository {}

class _Pc extends TerminalCubit {
  _Pc() : super(_Store()) {
    emit(
      state.copy(
        phase: ConnectionPhase.connected,
        capabilities: const {'feature_tests_v1'},
      ),
    );
  }
  final calls = <(String, Json)>[];
  final runs = <String, Json>{};
  final news = StreamController<String>.broadcast(sync: true);
  Object? broken;

  @override
  Stream<String> get testUpdates => news.stream;

  List<Json> of(String type) => [
    for (final (t, p) in calls)
      if (t == type) p,
  ];

  @override
  Future<Json> request(
    String type, [
    Json params = const {},
    Duration timeout = const Duration(seconds: 30),
  ]) async {
    calls.add((type, params));
    if (broken case final e?) throw e;
    switch (type) {
      case 'uji_runs':
        return {
          'items': [
            for (final r in runs.values)
              if (params['run'] == null || params['run'] == r['id']) r,
          ],
        };
      case 'uji_media':
        final all = base64Decode(
          '${params['file']}'.contains('hp') ? _tall : _wide,
        );
        // In two pieces, like a large one.
        final from = params['offset'] as int, half = all.length ~/ 2 + 1;
        return {
          'offset': from,
          'size': all.length,
          'data': base64Encode(all.sublist(from, from == 0 ? half : null)),
        };
      case 'uji_again':
        runs['t2'] = {...live(), 'id': 't2'};
        return {'run': 't2'};
    }
    return {};
  }
}

Json act(String kind, [String on = '']) => {
  'aksi': kind,
  if (on.isNotEmpty) 'di': {'role': 'input', 'name': on},
};

Json screen(int worker, String name, String file, Json doing) => {
  'worker': worker,
  'name': name,
  'step': 3,
  'act': doing,
  'file': file,
  'trail': [
    {'apa': act('klik', 'Sign in'), 'at': 2100},
    {'apa': doing, 'at': 72000},
  ],
};

Json live() {
  final now = DateTime.now().millisecondsSinceEpoch;
  return {
    'id': 't1',
    'title': 'Uji pendaftaran merchant',
    'state': 'berjalan',
    // The PC's clock is an hour ahead.
    'started': now + 3600000 - 65000,
    'ended': null,
    'now': now + 3600000,
    'steps': [
      {'name': 'Buat merchant', 'kind': 'now', 'detail': ''},
      {'name': 'Tampilan HP', 'kind': 'now', 'detail': ''},
      {'name': 'Cari merchant', 'kind': 'wait', 'detail': ''},
    ],
    'screens': [
      screen(1, 'Buat merchant', '1.jpg', act('isi', 'Phone number *')),
      screen(2, 'Tampilan HP', '2-hp.jpg', act('klik', 'Menu')),
    ],
    'defects': <Json>[],
  };
}

Json ended() => {
  ...live(),
  'state': 'gagal',
  'ended': (live()['started'] as int) + 23000,
  'screens': <Json>[],
  'steps': [
    {
      'name': 'Cari merchant',
      'kind': 'blocked',
      'detail': 'butuh "Buat merchant" lulus dulu',
    },
    {'name': 'Tampilan HP', 'kind': 'pass', 'detail': ''},
    {'name': 'Buat merchant', 'kind': 'fail', 'detail': 'x', 'at': 9000},
  ],
  'defects': [
    {
      'title': 'Tersimpan tepat satu',
      'expected': '/api/m?q={phone} menyimpan tepat 1 data',
      'seen': '0 data tersimpan, seharusnya 1',
      'again': true,
    },
  ],
  'poster': '9.jpg',
  'video': {'file': 'video-jarwo.mp4', 'ended': null},
  'report': true,
};

void main() {
  late _Pc pc;
  late TestFeed feed;
  final drafts = <String>[];

  Future<void> show(
    WidgetTester tester,
    Widget child, {
    Locale locale = const Locale('id'),
    Size size = const Size(390, 844),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: const [Locale('id'), Locale('en')],
        localizationsDelegates: const [
          InterfaceLanguage.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: child,
      ),
    );
    await tester.pump();
  }

  Widget page([String id = 't1']) => TestWatchScreen(
    feed: feed,
    id: id,
    project: 'toko',
    files: null,
    draft: drafts.add,
  );

  Future<void> start(WidgetTester tester, Json run) async {
    pc = _Pc()..runs['t1'] = run;
    feed = TestFeed(pc, 's1', () {});
    drafts.clear();
    addTearDown(pc.close);
    await tester.pump();
    await tester.pump();
  }

  /// A test may not end while the feed still waits for its next look.
  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    feed.dispose();
  }

  ChatItem row(String result) =>
      ChatItem(ChatKind.tool, '', name: 'mcp__x__uji_fitur', result: result);

  testWidgets('A run takes the place of the call that made it', (t) async {
    await start(t, ended()..['ended'] = 1000);
    final said = ChatItem(ChatKind.agent, 'Selesai');
    final rows = [row('id: t1\nfolder: D:/x\nRun this'), said];
    final items = feed.items(rows);
    expect(items.length, 2);
    expect(feed.card(items.first, 'toko', null, (_) {}), isA<TestCard>());
    // Its call is not among the rows and it ended long ago: no card.
    expect(feed.items([said]), [said]);
    // Another test of the agent's keeps its row, and is asked for once.
    final asked = pc.of('uji_runs').length;
    final other = row('id: t9\nfolder: D:/x');
    expect(feed.items([other]), [other]);
    feed.items([other]);
    await t.pump();
    expect(pc.of('uji_runs').length, asked + 1);
    await leave(t);
  });

  testWidgets('News of another session is not asked for', (t) async {
    await start(t, ended());
    final asked = pc.of('uji_runs').length;
    pc.news.add('s2');
    await t.pump();
    expect(pc.of('uji_runs').length, asked);
    pc.news.add('s1');
    await t.pump();
    expect(pc.of('uji_runs').length, asked + 1);
    await leave(t);
  });

  testWidgets('All screens, one of them, and back', (t) async {
    await start(t, live());
    await show(t, page());
    expect(find.text('Mengisi Phone number'), findsOneWidget);
    expect(find.text('0/3 selesai'), findsOneWidget);
    expect(
      find.textContaining(RegExp(r'^2 layar · 1 menit \d+ detik$')),
      findsOneWidget,
    );
    await t.tap(find.text('Buat merchant'));
    await t.pump();
    expect(find.text('sekarang'), findsOneWidget);
    expect(find.text('Menekan Sign in'), findsOneWidget);
    expect(find.text('0.02'), findsOneWidget);
    await t.tap(find.text('Tampilan HP'));
    await t.pump();
    expect(find.text('Menekan Menu'), findsOneWidget);
    await t.binding.handlePopRoute();
    await t.pump();
    expect(find.text('Uji pendaftaran merchant'), findsOneWidget);
    await leave(t);
  });

  testWidgets('Pause and stop go to this run of this session', (t) async {
    await start(t, live());
    await show(t, page());
    await t.tap(find.byTooltip('Jeda'));
    await t.pump();
    await t.pump();
    pc.runs['t1'] = live()..['paused'] = true;
    await feed.refresh();
    await t.pump();
    expect(find.textContaining('dijeda'), findsOneWidget);
    await t.tap(find.byTooltip('Lanjutkan'));
    await t.pump();
    await t.pump();
    expect(pc.of('uji_pause').map((p) => p['on']), [true, false]);
    await t.tap(find.text('Hentikan'));
    await t.pump();
    await t.pump();
    expect(pc.of('uji_stop').single, {'id': 's1', 'run': 't1'});
    await leave(t);
  });

  testWidgets('Full screen turns with the page and leaves when it ends', (
    t,
  ) async {
    final turned = <Object?>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          turned.add('${(call.arguments as List).firstOrNull}'.split('.').last);
        }
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await start(t, live());
    await show(t, page());
    await t.tap(find.text('Buat merchant'));
    await t.pump();
    await t.pump();
    await t.tap(find.byTooltip('Layar penuh'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.byType(TestFullScreen), findsOneWidget);
    expect(turned, ['landscapeLeft']);
    // The next one is a page at a phone's size.
    await t.fling(find.byType(TestFullScreen), const Offset(-200, 0), 800);
    await t.pump();
    expect(turned.last, 'portraitUp');
    expect(find.text('Menekan Menu'), findsOneWidget);
    // On its side there is room for the others and for pausing.
    t.view.physicalSize = const Size(700, 330);
    await t.pump();
    expect(find.byTooltip('Jeda'), findsOneWidget);
    await t.tap(find.text('Buat merchant'));
    await t.pump();
    expect(turned.last, 'landscapeLeft');
    t.view.physicalSize = const Size(390, 844);
    pc.runs['t1'] = ended();
    await feed.refresh();
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(TestFullScreen), findsNothing);
    expect(turned.last, 'null', reason: 'the phone turns freely again');
    expect(find.text('Tersimpan tepat satu'), findsOneWidget);
    await leave(t);
  });

  testWidgets('What came out, in English, to the chat and once more', (
    t,
  ) async {
    await start(t, ended());
    await show(t, page(), locale: const Locale('en'));
    expect(find.text('0 records kept, expected 1'), findsOneWidget);
    expect(
      find.text('/api/m?q={phone} keeps exactly 1 record'),
      findsOneWidget,
    );
    expect(find.text('failed · 23 seconds'), findsOneWidget);
    expect(find.text('1 of 3 passed'), findsOneWidget);
    expect(find.text('not run, needs Buat merchant to pass'), findsOneWidget);
    expect(find.byTooltip('Play recording'), findsOneWidget);
    await t.tap(find.text('Run again'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(pc.of('uji_again').single, {'id': 's1', 'run': 't1'});
    expect(find.text('0/3 done'), findsOneWidget);
    await t.pumpWidget(const SizedBox());

    await show(
      t,
      Builder(
        builder: (c) => TextButton(
          onPressed: () => unawaited(
            Navigator.push(c, MaterialPageRoute<void>(builder: (_) => page())),
          ),
          child: const Text('go'),
        ),
      ),
    );
    await t.tap(find.text('go'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.text('Kirim ke chat'));
    await t.pump();
    expect(drafts.single, contains('Terlihat: 0 data tersimpan, seharusnya 1'));
    expect(drafts.single, contains('.jarwo/uji/t1/laporan.md'));
    await leave(t);
  });

  testWidgets('An order the PC refuses is said, not lost', (t) async {
    await start(t, live());
    await show(t, page());
    pc.broken = StateError('Uji tidak ada');
    await t.tap(find.text('Hentikan'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('0/3 selesai'), findsOneWidget);
    await leave(t);
  });

  testWidgets('Nothing runs over on a small phone with large text', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    for (final locale in const [Locale('id'), Locale('en')]) {
      for (final run in [live(), ended(), live()..['screens'] = <Json>[]]) {
        await start(t, run);
        for (final child in [
          page(),
          Scaffold(
            body: ListView(
              children: [
                TestCard(feed: feed, run: feed.runs['t1']!, open: (_) {}),
              ],
            ),
          ),
          if (run['state'] == 'berjalan')
            TestFullScreen(feed: feed, id: 't1', worker: 1, pause: (_) {}),
        ]) {
          for (final size in const [Size(320, 640), Size(640, 320)]) {
            await show(t, child, locale: locale, size: size);
            await t.pump(const Duration(milliseconds: 100));
          }
        }
        await leave(t);
      }
    }
  });

  test('A worker between two scenarios keeps its picture for a moment', () {
    final at = DateTime(2026);
    final two = FeatureTest.fromJson(live(), at);
    final one = FeatureTest.fromJson(
      live()..['screens'] = [screen(1, 'A', '3.jpg', act('gulir'))],
      at,
    );
    final held = holdScreens(const [], two, at);
    final soon = holdScreens(held, one, at.add(const Duration(seconds: 2)));
    expect(soon.map((s) => s.$1.file), ['3.jpg', '2-hp.jpg']);
    final later = holdScreens(soon, one, at.add(const Duration(seconds: 5)));
    expect(later.map((s) => s.$1.file), ['3.jpg']);
    expect(holdScreens(later, FeatureTest.fromJson(ended(), at), at), isEmpty);
  });

  test('Shapes, clocks and the engine\'s sentences', () {
    expect(jpegRatio(base64Decode(_wide)), 1.6);
    expect(jpegRatio(base64Decode(_tall)), closeTo(.46, .01));
    expect(jpegRatio(Uint8List.fromList([1, 2, 3, 4, 5])), isNull);
    expect(testClock(72000), '1.12');
    const en = InterfaceLanguage.english, id = InterfaceLanguage.indonesian;
    expect(duration(61, en), '1 minute 1 second');
    expect(duration(120, id), '2 menit');
    expect(
      engineSays('tampil "a (b)" setelah halaman dimuat ulang', en),
      'shows "a (b)" after a reload',
    );
    expect(engineSays('sesuatu yang baru', en), 'sesuatu yang baru');
    for (final (said, told) in [
      ('1 data tersimpan, seharusnya 0', '1 record kept, expected 0'),
      ('0 data tersimpan, seharusnya 1', '0 records kept, expected 1'),
      (
        '/api/m?q=08 tidak menyimpan tepat 1 data',
        '/api/m?q=08 does not keep exactly 1 record',
      ),
      ('tidak ada "A"; halaman "B"', 'no "A"; the page is "B"'),
      ('batas tercapai: jumlah langkah', 'limit reached: number of steps'),
      (
        'butuh perencana: model ragu. Yang ada di halaman: click link "Help"',
        'needs the agent: the model is not sure. On the page: click link "Help"',
      ),
      (
        'tidak bisa dibuktikan: Tersimpan: kolom "X" tidak ada di halaman',
        'no field "X" on the page',
      ),
    ]) {
      expect(engineSays(said, en), told);
    }
    expect(
      engineSays('tidak bisa dibuktikan: Tersimpan: halaman tidak terbaca', id),
      'halaman tidak terbaca',
    );
    expect(
      engineSays('butuh "A" lulus dulu', id),
      'tidak dijalankan, butuh A lulus',
    );
  });
}
