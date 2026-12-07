import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/app.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/credentials.dart';
import 'package:jarwo_terminal_mobile/presentation/chat_view.dart';
import 'package:jarwo_terminal_mobile/presentation/home_page.dart';
import 'package:jarwo_terminal_mobile/presentation/session_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoCredentials implements CredentialStore {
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

  void status(String value) => emit(
    state.copy(
      phase: ConnectionPhase.connected,
      capabilities: const {'transcript'},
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
    ),
  );

  void chunk(String data) => _chunks.add(TerminalChunk(id, data));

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
    expect(type, 'transcript');
    polls++;
    final pending = nextTranscript;
    nextTranscript = null;
    if (pending != null) return pending.future.timeout(timeout);
    final current = '$version';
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
    BlocProvider<TerminalCubit>.value(
      value: pc,
      child: MaterialApp(home: SessionPage(id: pc.id)),
    ),
  );
  await tester.pump(const Duration(milliseconds: 150));
  expect(find.text('Antre pesan ke codex…'), findsOneWidget);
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
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('finished Codex reply appears in Selesai with the session open', (
    tester,
  ) async {
    final pc = _Pc('finished-reply', workspace: 'Jarwo Mobile');
    addTearDown(pc.close);
    await tester.pumpWidget(
      BlocProvider<TerminalCubit>.value(
        value: pc,
        child: MaterialApp(home: HomePage(onToggleTheme: () {})),
      ),
    );
    await tester.tap(find.text('Jarwo Mobile'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    pc.chunk('\r\n• Jawaban akhir.\r\n─ Worked for 5s • 14:03 ─');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    pc.status('idle');
    await tester.pump();
    expect(find.text('Kirim pesan ke codex…'), findsOneWidget);
    await tester.pageBack();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Selesai'));
    await tester.pump();
    expect(
      find.descendant(
        of: find.byType(HomePage),
        matching: find.text('Jarwo Mobile'),
      ),
      findsOneWidget,
    );
    expect(find.text('● Selesai menjawab'), findsOneWidget);
    pc.status('busy');
    await tester.pump();
    expect(find.text('● Selesai menjawab'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('home and chat use the project as the session title', (
    tester,
  ) async {
    for (final (workspace, cwd, title) in [
      ('Jarwo Mobile', r'D:\Dev\repo\lib', 'Jarwo Mobile'),
      ('', 'D:\\Dev\\mobile-tools\\', 'mobile-tools'),
      ('', '', 'Codex baru'),
    ]) {
      final pc = _Pc('project-title-$title', workspace: workspace, cwd: cwd);
      pc.status('idle');
      addTearDown(pc.close);
      await tester.pumpWidget(
        BlocProvider<TerminalCubit>.value(
          value: pc,
          child: MaterialApp(home: HomePage(onToggleTheme: () {})),
        ),
      );
      await tester.pump();
      expect(find.text(title), findsOneWidget);
      await tester.tap(find.text(title));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(
        find.descendant(of: find.byType(AppBar), matching: find.text(title)),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    }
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
    expect(find.text('Antre pesan ke codex…'), findsOneWidget);

    final pollsBeforeIdle = pc.polls;
    pc.status('idle');
    await tester.pump();
    await tester.pump();
    expect(find.text('Kirim pesan ke codex…'), findsOneWidget);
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
    expect(find.text('Antre pesan ke codex…'), findsOneWidget);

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
    await tester.pumpWidget(JarwoApp(client: client));
    final context = tester.element(find.byType(Scaffold).first);
    expect(Localizations.localeOf(context), const Locale('id'));
    expect(MaterialLocalizations.of(context).copyButtonLabel, 'Salin');
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
