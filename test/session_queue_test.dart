import 'dart:async';

import 'helpers/test_app.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/agent_profile.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/saved_pc.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_chunk.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/pipeline/pipeline_repository_impl.dart';
import 'package:jarwo_terminal_mobile/presentation/session/session_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_view.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/design_card.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoCredentials implements CredentialRepository {
  @override
  Future<SavedPc?> read() async => null;

  @override
  Future<void> save(SavedPc value) async {}

  @override
  Future<void> clear() async {}
}

class _Pc extends TerminalCubit {
  _Pc(this.id, {this.workspace = '', this.cwd = ''}) : super(_NoCredentials()) {
    status('busy');
  }

  final String id;
  final String workspace, cwd;
  final _chunks = StreamController<TerminalChunk>.broadcast();
  final inputs = <String>[];
  List<Json> items = [];
  Completer<Json>? nextTranscript;
  int version = 1, polls = 0;
  bool screenOnly = false;
  List<Json>? designsOnPc;

  void status(String value) => emit(
    state.copyWith(
      phase: ConnectionPhase.connected,
      capabilities: {'transcript', if (designsOnPc != null) 'designs'},
      sessions: [
        TerminalSession.fromJson({
          'id': id,
          'agent': 'codex',
          'title': 'Codex baru',
          'workspace': workspace,
          'cwd': cwd,
          'alive': true,
          'state': value,
        }),
      ],
      error: null,
    ),
  );

  void chunk(String data) => _chunks.add(TerminalChunk(id, data));

  void legacyHandoff() => emit(
    state.copyWith(
      agents: [
        AgentProfile.fromJson({'id': 'claude', 'name': 'Claude Code'}),
      ],
      sessions: [
        TerminalSession.fromJson({
          'id': id,
          'title': 'Codex baru',
          'agent': 'claude',
          'chain': ['codex', 'claude'],
          'workspace': 'jarwo-terminal',
          'alive': true,
          'state': 'busy',
        }),
      ],
      error: null,
    ),
  );

  void grouped() => emit(
    state.copyWith(
      sessions: [
        for (final entry in [
          'session-100001',
          'session-100002',
          'session-100003',
        ])
          TerminalSession.fromJson({
            'id': entry,
            'workspace': 'ros-learning',
            'agent': 'codex',
            'title': entry.endsWith('3') ? 'Periksa node' : 'Codex baru',
            'alive': true,
            'state': 'idle',
            'detail': 'menunggu input',
          }),
      ],
      error: null,
    ),
  );

  void disconnect() => emit(
    state.copyWith(
      phase: ConnectionPhase.reconnecting,
      syncedMs: DateTime.now().millisecondsSinceEpoch,
      error: null,
    ),
  );

  @override
  Stream<TerminalChunk> get output => _chunks.stream;

  @override
  void attach(String id) =>
      _chunks.add(TerminalChunk(id, '✻ Working…\r\n', snapshot: true));

  @override
  void detach(String id) {}

  @override
  void sendInput(String id, String data) => inputs.add(data);

  @override
  Future<Json> request(
    String type, [
    Json params = const {},
    Duration timeout = const Duration(seconds: 30),
  ]) async {
    if (type == 'designs') return {'items': designsOnPc};
    expect(type, 'transcript');
    polls++;
    final pending = nextTranscript;
    nextTranscript = null;
    if (pending != null) return pending.future.timeout(timeout);
    final current = '$version';
    if (screenOnly) return {'source': 'screen', 'version': current};
    return {
      'source': 'jsonl',
      'version': current,
      if (params['after'] == current) 'unchanged': true else 'items': items,
    };
  }

  @override
  Future<void> close() async {
    await _chunks.close();
    await super.close();
  }
}

Future<void> _open(WidgetTester tester, _Pc pc) async {
  addTearDown(pc.close);
  await tester.pumpWidget(
    testApp(
      terminal: pc,
      home: SessionScreen(id: pc.id),
    ),
  );
  await tester.pump(const Duration(milliseconds: 150));
  expect(find.text('Antre pesan'), findsOneWidget);
}

/// The whole shell around [pc], as the app shows it.
Future<void> _shell(WidgetTester tester, _Pc pc) async {
  final pipeline = PipelineCubit(PipelineRepositoryImpl(pc), pc);
  addTearDown(pc.close);
  addTearDown(pipeline.close);
  await tester.pumpWidget(testApp(terminal: pc, pipeline: pipeline));
  // The router builds the tabs, then their first pages.
  for (var i = 0; i < 4; i++) {
    await tester.pump();
  }
}

Finder _inDrawer(String text) =>
    find.descendant(of: find.byType(Drawer), matching: find.text(text));

Future<void> _openDrawer(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Daftar sesi'));
  await tester.pumpAndSettle();
}

Future<void> _send(WidgetTester tester, _Pc pc, String message) async {
  await tester.enterText(find.byType(TextField), message);
  await tester.pump();
  await tester.tap(find.byTooltip('Kirim'));
  await tester.pump();
  expect(pc.inputs.last, '\x1b[200~$message\x1b[201~');
  pc.chunk('\r\n› $message\r\n');
  await tester.pump();
  // Stream cancellation can complete outside the widget's fake clock.
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 250));
  await tester.pump();
  expect(pc.inputs.last, '\r');
}

Json _user(String message) => {'k': 'user', 'text': message};
Json _agent(String message) => {'k': 'agent', 'text': message};

void main() {
  testWidgets('missing design event recovers at idle without duplicate cards', (
    tester,
  ) async {
    final pc = _Pc('mobile-preview')..designsOnPc = [];
    pc.status('busy');
    await _open(tester, pc);
    expect(find.byType(DesignCard), findsNothing);
    pc.designsOnPc = [
      for (final session in [pc.id, 'different-session'])
        {
          'session': session,
          'id': '123-$session',
          'kind': 'hasil',
          'title': 'Chat mobile',
          'at': 123,
          'screens': [
            for (final name in ['Thumbnail', 'Aktivitas'])
              {
                'name': name,
                'images': [
                  {'path': '/tmp/$name.png'},
                ],
              },
          ],
        },
    ];
    pc.status('idle');
    await tester.pump();
    await tester.pump();
    expect(find.byType(DesignCard), findsOneWidget);
    expect(find.text('Thumbnail'), findsOneWidget);
    expect(find.text('Aktivitas'), findsOneWidget);
    pc.items = [
      {
        'k': 'tool',
        'name': 'tampilkan_desain',
        'result': '[design:123-mobile-preview]',
      },
      _agent('PNG terkirim'),
    ];
    pc.version++;
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.byType(DesignCard), findsOneWidget);
    expect(
      tester.widget<DesignCard>(find.byType(DesignCard)).set!.session,
      pc.id,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('handoff header follows the active agent on older hosts', (
    tester,
  ) async {
    final pc = _Pc('handoff')..legacyHandoff();
    await _shell(tester, pc);
    await _openDrawer(tester);
    await tester.tap(_inDrawer('jarwo-terminal'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 550));
    expect(find.text('Codex baru'), findsNothing);
    expect(find.text('Claude Code baru'), findsOneWidget);
    expect(find.text('Antre pesan'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('historical placeholders follow multiple hops, custom names stay', () {
    final state = TerminalState(
      agents: [
        AgentProfile.fromJson({'id': 'local', 'name': 'Local Agent'}),
      ],
    );
    // Placeholder in the language of the app; a name of the owner's stays.
    String english(String title) => state.sessionTitle(
      TerminalSession.fromJson({'id': 'e', 'title': title, 'agent': 'codex'}),
      english: true,
    );
    expect(english('Codex baru'), 'New Codex');
    expect(english('Kasir baru'), 'Kasir baru');
    String displayed(String title, List<String> chain) => state.sessionTitle(
      TerminalSession.fromJson({
        'title': title,
        'agent': chain.last,
        'chain': chain,
      }),
    );
    const chain = ['codex@22', 'claude', 'local'];
    expect(displayed('Codex baru', chain), 'Local Agent baru');
    expect(displayed('Claude Code baru', ['claude', 'codex']), 'Codex baru');
    expect(displayed('Codex baru', ['claude']), 'Codex baru');
    expect(displayed('Desain baru', chain), 'Desain baru');
    expect(displayed('Uji Codex baru', chain), 'Uji Codex baru');
  });

  testWidgets('terminal queries are never sent as chat input', (tester) async {
    final pc = _Pc('terminal-query-session');
    await _open(tester, pc);

    pc.chunk('\x1b[c\x1b[6n\x1b]10;?\x07\x1b]11;?\x07');
    await tester.pump(const Duration(milliseconds: 150));

    expect(pc.inputs, isEmpty);
    await _send(tester, pc, 'Lanjut');
    expect(pc.inputs, ['\x1b[200~Lanjut\x1b[201~', '\r']);
  });

  testWidgets('the session drawer lists asking sessions and searches', (
    tester,
  ) async {
    final pc = _Pc('grouped-session', workspace: 'Jarwo Mobile');
    pc.status('ask');
    await _shell(tester, pc);
    await _openDrawer(tester);
    expect(find.text('Butuh jawaban'), findsOneWidget);
    expect(_inDrawer('Jarwo Mobile'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'tidak ada');
    await tester.pump();
    expect(_inDrawer('Jarwo Mobile'), findsNothing);
    expect(find.text('Tidak ada sesi yang cocok.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Jarwo');
    await tester.pump();
    expect(_inDrawer('Jarwo Mobile'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'finished Codex reply appears in Terakhir with the session open',
    (tester) async {
      final pc = _Pc('finished-reply', workspace: 'Jarwo Mobile');
      await _shell(tester, pc);
      await _openDrawer(tester);
      await tester.tap(_inDrawer('Jarwo Mobile'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 550));
      pc.chunk('\r\n• Jawaban akhir.\r\n─ Worked for 5s • 14:03 ─');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      pc.status('idle');
      await tester.pump();
      expect(find.text('Pesan ke codex'), findsOneWidget);
      await _openDrawer(tester);
      expect(find.text('Terakhir'), findsOneWidget);
      expect(find.text('codex · Selesai menjawab'), findsOneWidget);
      pc.status('busy');
      await tester.pump();
      await tester.pump();
      expect(find.text('Terakhir'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('drawer and chat show the project alongside the session', (
    tester,
  ) async {
    for (final (workspace, cwd, title) in [
      ('Jarwo Mobile', r'C:\work\repo\lib', 'Jarwo Mobile'),
      ('', 'D:\\Dev\\mobile-tools\\', 'mobile-tools'),
      ('', '', 'Codex baru'),
    ]) {
      final pc = _Pc('project-title-$title', workspace: workspace, cwd: cwd);
      pc.status('idle');
      await _shell(tester, pc);
      await _openDrawer(tester);
      expect(_inDrawer(title), findsOneWidget);
      await tester.tap(_inDrawer(title));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 550));
      expect(find.byType(SessionScreen), findsOneWidget);
      expect(find.text('Codex baru'), findsOneWidget);
      expect(find.text('Tersambung'), findsOneWidget);
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text(title)),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets(
    'compact chat header opens the menu and terminal without sending input',
    (tester) async {
      tester.view
        ..physicalSize = const Size(360, 800)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final pc = _Pc(
        'header',
        workspace: 'Sebuah nama proyek yang sangat panjang',
      );
      SharedPreferences.setMockInitialValues({
        'jarwo_terminal.active_session': pc.id,
      });
      await _shell(tester, pc);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 550));
      await tester.tap(find.text('Codex baru'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Hentikan sesi'), findsOneWidget);
      await tester.tap(find.text('Percakapan'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.enterText(find.byType(TextField), 'Draft lokal');
      await tester.tap(find.byTooltip('Buka terminal'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(NavigationBar), findsNothing);
      await tester.tap(find.byType(BackButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(NavigationBar), findsNothing);
      expect(find.text('Draft lokal'), findsOneWidget);
      pc.status('ask');
      await tester.pump();
      expect(find.text('Butuh jawaban'), findsOneWidget);
      pc.disconnect();
      await tester.pump();
      expect(find.text('Offline'), findsOneWidget);
      expect(pc.inputs, isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('project groups preserve distinct sessions and search by ID', (
    tester,
  ) async {
    final pc = _Pc('session-100002')..grouped();
    await _shell(tester, pc);
    expect(find.text('ros-learning'), findsOneWidget);
    await _openDrawer(tester);
    expect(_inDrawer('ros-learning'), findsOneWidget);
    expect(_inDrawer('3 sesi'), findsOneWidget);
    expect(_inDrawer('Periksa node'), findsNothing);
    await tester.tap(_inDrawer('ros-learning'));
    await tester.pumpAndSettle();
    expect(_inDrawer('#100001 · Codex baru'), findsOneWidget);
    expect(_inDrawer('#100002 · Codex baru'), findsOneWidget);
    expect(_inDrawer('Periksa node'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '100002');
    await tester.pumpAndSettle();
    await tester.tap(_inDrawer('ros-learning'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 550));
    expect(
      tester.widget<SessionScreen>(find.byType(SessionScreen)).id,
      'session-100002',
    );
    expect(find.byType(NavigationBar), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('swipe and system Back return to Work without losing draft', (
    tester,
  ) async {
    final pc = _Pc('activity-session', workspace: 'Workspace A')..status('ask');
    await _shell(tester, pc);
    await tester.tap(find.text('Pekerjaan'));
    await tester.pumpAndSettle();
    Future<void> open() async {
      await tester.tap(find.text('Menunggu jawabanmu'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(NavigationBar), findsNothing);
    }

    await open();
    await tester.enterText(find.byType(TextField), 'Draf tersimpan');
    await tester.dragFrom(const Offset(3, 340), const Offset(650, 0));
    await tester.pumpAndSettle();
    expect(find.byType(SessionScreen), findsNothing);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      workTab,
    );
    await open();
    expect(find.text('Draf tersimpan'), findsOneWidget);
    await tester.tap(find.byTooltip('Buka terminal'));
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(ChatView), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      workTab,
    );
    expect(pc.inputs, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'a review log never confirms a prompt or exposes internal output',
    (tester) async {
      const message = 'Uji lampiran';
      final pc = _Pc('review-log')..items = [_user('awal')];
      await _open(tester, pc);
      await _send(tester, pc, message);
      pc.items = [
        _user(message),
        _user(
          '<guardian_context_omission>internal</guardian_context_omission>',
        ),
        _agent('internal decision'),
      ];
      pc.version++;
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(find.text('internal decision'), findsNothing);
      // Still waiting for the CLI's turn to end, not confirmed by the log.
      expect(find.text('Antre'), findsOneWidget);
      expect(pc.inputs, ['\x1b[200~$message\x1b[201~', '\r']);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('without a transcript the screen confirms a queued message', (
    tester,
  ) async {
    const message = 'Periksa kartu perubahan';
    final pc = _Pc('screen-queue')..screenOnly = true;
    await _open(tester, pc);
    await _send(tester, pc, message);
    // Codex redraws: the composer echo is gone while the turn goes on.
    pc.chunk('\x1b[2J\x1b[H✻ Working…\r\n');
    await tester.pump(const Duration(milliseconds: 200));
    // A long turn: the message waits in the CLI, never "Unconfirmed".
    await tester.pump(const Duration(seconds: 45));
    expect(find.text('Antre'), findsOneWidget);
    expect(find.text('Belum terkonfirmasi'), findsNothing);

    pc.status('idle');
    await tester.pump();
    await tester.pump();
    expect(find.text('Antre'), findsOneWidget);
    pc.chunk('\r\n› $message\r\n\r\n• Sudah saya periksa.\r\n');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    expect(find.text('Antre'), findsNothing);
    expect(find.text('Belum terkonfirmasi'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a message the screen never shows ends as dismissible', (
    tester,
  ) async {
    const message = 'Pesan yang hilang';
    final pc = _Pc('screen-lost')..screenOnly = true;
    await _open(tester, pc);
    await _send(tester, pc, message);
    pc.chunk('\x1b[2J\x1b[H✻ Working…\r\n');
    await tester.pump(const Duration(milliseconds: 200));
    pc.status('idle');
    await tester.pump();
    await tester.pump();
    expect(find.text('Antre'), findsOneWidget);
    await tester.pump(const Duration(seconds: 33));
    await tester.pump();
    expect(find.text('Belum terkonfirmasi'), findsOneWidget);
    await tester.tap(find.byTooltip('Sembunyikan status di HP'));
    await tester.pump();
    expect(find.text('Belum terkonfirmasi'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('idle after the final output updates the composer and polls', (
    tester,
  ) async {
    const message = 'Periksa sekali lagi';
    final pc = _Pc('idle-after-output')..items = [_user(message)];
    await _open(tester, pc);
    await _send(tester, pc, message);
    expect(find.text('Antre'), findsOneWidget);
    expect(pc.inputs, ['\x1b[200~$message\x1b[201~', '\r']);

    // The final bytes arrive while the PC is still busy. A working line
    // remains in the terminal history and there are no further chunks.
    pc.chunk('\r\n• Selesai memeriksa.');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('Antre pesan'), findsOneWidget);

    final pollsBeforeIdle = pc.polls;
    pc.status('idle');
    await tester.pump();
    await tester.pump();
    expect(find.text('Pesan ke codex'), findsOneWidget);
    expect(pc.polls, pollsBeforeIdle + 1);
    expect(find.text('Antre'), findsOneWidget);

    final messagesInChat = find.descendant(
      of: find.byType(ChatView),
      matching: find.text(message),
    );
    pc.items = [...pc.items, _agent(message)];
    pc.version++;
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.text('Antre'), findsOneWidget);
    expect(messagesInChat, findsNWidgets(2));

    pc.items = [...pc.items, _user(message)];
    pc.version++;
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(find.text('Antre'), findsNothing);
    expect(messagesInChat, findsNWidgets(3));
    expect(pc.inputs, ['\x1b[200~$message\x1b[201~', '\r']);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('no stop button at rest, whatever the terminal draws again', (
    tester,
  ) async {
    final pc = _Pc('old-line')..items = [_agent('Selesai.')];
    await _open(tester, pc);
    expect(find.byTooltip('Interupsi agen (Esc)'), findsOneWidget);
    pc.status('idle');
    await tester.pump();
    pc.chunk('\r\n✻ Pondering… (12s · ↓ 1.2k tokens)\r\n');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.byTooltip('Interupsi agen (Esc)'), findsNothing);
    expect(find.text('Pondering…'), findsNothing);
    pc.status('busy');
    await tester.pump();
    await tester.pump();
    expect(find.byTooltip('Interupsi agen (Esc)'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('one transcript message confirms only one identical send', (
    tester,
  ) async {
    const message = 'Cek ulang';
    final pc = _Pc('repeated-messages')..items = [_agent('Sedang bekerja')];
    await _open(tester, pc);
    await _send(tester, pc, message);
    await _send(tester, pc, message);
    expect(find.text('Antre'), findsNWidgets(2));

    pc.items = [...pc.items, _user(message)];
    pc.version++;
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pump();
    expect(find.text('Antre'), findsOneWidget);
    expect(find.text('Antre pesan'), findsOneWidget);

    pc.items = [...pc.items, _user(message)];
    pc.version++;
    pc.status('idle');
    await tester.pump();
    await tester.pump();
    expect(find.text('Antre'), findsNothing);
    expect(pc.inputs.where((input) => input == '\r'), hasLength(2));

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('idle refresh follows a transcript request already in flight', (
    tester,
  ) async {
    const reply = 'Respons akhir tersedia';
    final pc = _Pc('response-after-in-flight-poll')
      ..items = [_user('Periksa hasil')];
    await _open(tester, pc);
    final pending = pc.nextTranscript = Completer<Json>();
    await tester.pump(const Duration(milliseconds: 900));
    expect(pc.polls, 2);

    pc.items = [...pc.items, _agent(reply)];
    pc.version++;
    pc.status('idle');
    await tester.pump();
    expect(pc.polls, 2);

    pending.complete({'source': 'jsonl', 'version': '1', 'unchanged': true});
    await tester.pump();
    await tester.pump();
    expect(find.text(reply, findRichText: true), findsOneWidget);
    expect(pc.polls, 3);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('a missing transcript response does not stall the open chat', (
    tester,
  ) async {
    const reply = 'Respons terbaru setelah jaringan lambat';
    final pc = _Pc('response-after-missing-poll')
      ..items = [_user('Periksa hasil')];
    await _open(tester, pc);
    final pending = pc.nextTranscript = Completer<Json>();
    await tester.pump(const Duration(milliseconds: 900));
    expect(pc.polls, 2);

    pc.chunk('\r\n• $reply');
    pc.items = [...pc.items, _agent(reply)];
    pc.version++;
    pc.status('idle');
    await tester.pump();
    expect(find.text('Periksa hasil'), findsOneWidget);

    await tester.pump(const Duration(seconds: 10));
    await tester.pump();
    final visible = find.text(reply, findRichText: true).evaluate().length;
    // A reply to the expired request must not replace the newer transcript.
    pending.complete({
      'source': 'jsonl',
      'version': '1',
      'items': [_user('Periksa hasil')],
    });
    await tester.pump();
    expect(visible, 1);
    expect(find.text(reply, findRichText: true), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Flutter provides built-in labels in Indonesian', (tester) async {
    final client = TerminalCubit(_NoCredentials());
    addTearDown(client.close);
    await tester.pumpWidget(await wholeApp(client));
    await tester.pump();
    final context = tester.element(find.byType(Scaffold).first);
    expect(Localizations.localeOf(context), const Locale('id'));
    expect(MaterialLocalizations.of(context).copyButtonLabel, 'Salin');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
