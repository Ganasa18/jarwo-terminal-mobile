import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/services/terminal/screen_reader.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/saved_pc.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_chunk.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';
import 'package:jarwo_terminal_mobile/presentation/session/session_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/menu_card.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:xterm/xterm.dart';

final _rule = '─' * 100;

/// Claude Code 2.1.334, as recorded.
final _question = [
  _rule,
  '←  ☐ Tugas  ☐ Target  ✔ Submit  →',
  '',
  '│ Pekerjaan mana yang saya ambil berikutnya, dan kenapa itu yang',
  '│ paling penting sekarang?',
  '',
  '❯ 1. Uji pipeline (Recommended)',
  '     Jalankan satu kartu kecil dari awal sampai selesai, lalu catat waktu di',
  '     setiap langkahnya.',
  '  2. Uji Skill',
  '     Uji nyala dan mati skill.',
  '  3. Type something.',
  _rule,
  '  4. Chat about this',
  '',
  'Enter to select · Tab/Arrow keys to navigate · Esc to cancel',
];

final _multiple = [
  _rule,
  '←  ☒ Tugas  ☒ Target  ✔ Submit  →',
  '',
  'Target mana saja?',
  '',
  '  1. [✔] PC',
  '         Windows',
  '  2. [ ] HP',
  '         Android',
  '❯ 3. [ ] Type something',
  '     Submit',
  _rule,
  '  4. Chat about this',
  '',
  'Enter to select · Tab/Arrow keys to navigate · Esc to cancel',
];

final _trust = [
  _rule,
  ' Accessing workspace:',
  '',
  r' C:\work\my-app',
  '',
  ' Quick safety check: Is this a project you created or one you trust?',
  " Claude Code'll be able to read, edit, and execute files here.",
  '',
  ' Security guide',
  '',
  ' ❯ No, exit',
  '   Yes, I trust this folder',
  '',
  ' Enter to confirm · Esc to cancel',
];

ScreenMenu? _menu(List<String> lines) {
  final t = Terminal(maxLines: 200)..resize(120, 30);
  t.write(lines.join('\r\n'));
  return readScreenInfo(t).menu;
}

class _NoCredentials implements CredentialRepository {
  @override
  Future<SavedPc?> read() async => null;

  @override
  Future<void> save(SavedPc value) async {}

  @override
  Future<void> clear() async {}
}

class _Pc extends TerminalCubit {
  _Pc(this.lines) : super(_NoCredentials()) {
    emit(
      state.copyWith(
        phase: ConnectionPhase.connected,
        capabilities: {'transcript', 'keys', 'submit_v1'},
        sessions: [
          TerminalSession.fromJson({
            'id': 's1',
            'agent': 'claude',
            'title': 'Claude',
            'alive': true,
            'state': 'idle',
          }),
        ],
        error: null,
      ),
    );
  }

  final List<String> lines;
  final keys = <List<String>>[];

  /// Raw input, and messages submitted.
  final typed = <String>[], sent = <String>[];
  final _chunks = StreamController<TerminalChunk>.broadcast();

  void show(List<String> lines) =>
      _chunks.add(TerminalChunk('s1', lines.join('\r\n'), snapshot: true));

  @override
  Stream<TerminalChunk> get output => _chunks.stream;

  @override
  void attach(String id) => show(lines);

  @override
  void detach(String id) {}

  @override
  void sendKeys(String id, List<String> keys) => this.keys.add(keys);

  @override
  void sendInput(String id, String data) => typed.add(data);

  @override
  Future<Json> request(
    String type, [
    Json params = const {},
    Duration timeout = const Duration(seconds: 30),
  ]) async {
    if (type == 'submit') sent.add('${params['text']}');
    return {'source': 'jsonl', 'version': '1', 'items': <Json>[]};
  }

  @override
  Future<void> close() async {
    await _chunks.close();
    await super.close();
  }
}

Future<_Pc> _open(WidgetTester tester, List<String> lines) async {
  final pc = _Pc(lines);
  addTearDown(pc.close);
  await tester.pumpWidget(
    BlocProvider<TerminalCubit>.value(
      value: pc,
      child: const MaterialApp(home: SessionScreen(id: 's1')),
    ),
  );
  await _settle(tester);
  expect(find.byType(MenuCard), findsOneWidget);
  return pc;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pump(const Duration(milliseconds: 200));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a question with descriptions keeps every option', () {
    final menu = _menu(_question)!;
    expect(
      menu.question,
      'Pekerjaan mana yang saya ambil berikutnya, dan kenapa itu yang '
      'paling penting sekarang?',
    );
    expect(menu.options, [
      'Uji pipeline (Recommended) · Jalankan satu kartu kecil dari awal '
          'sampai selesai, lalu catat waktu di setiap langkahnya.',
      'Uji Skill · Uji nyala dan mati skill.',
      'Type something.',
      'Chat about this',
    ]);
    expect(menu.selected, 0);
    expect(menu.isTyped(2), isTrue);
    expect(menu.permission, isNull);
  });

  test('a multiple choice counts its Submit row', () {
    final menu = _menu(_multiple)!;
    expect(menu.options, [
      '☑ PC · Windows',
      '☐ HP · Android',
      '☐ Type something',
      'Submit',
      'Chat about this',
    ]);
    expect(menu.multiple, isTrue);
    expect(menu.typing, isTrue);

    final onSubmit = _menu([
      for (final line in _multiple)
        line.startsWith('❯')
            ? '  3. [ ] Type something'
            : line == '     Submit'
            ? '❯    Submit'
            : line,
    ])!;
    expect(onSubmit.selected, 3);
    expect(onSubmit.typing, isFalse);
  });

  test('the answers are reviewed before they are sent', () {
    final menu = _menu([
      _rule,
      '←  ☒ Tugas  ☒ Target  ✔ Submit  →',
      '',
      'Review your answers',
      '',
      ' │ ● Pekerjaan mana?',
      '   → ungu tua',
      ' ● Target mana saja?',
      '   → PC',
      '',
      '❯ 1. Submit answers',
      '  2. Cancel',
    ])!;
    expect(
      menu.question,
      'Review your answers\n● Pekerjaan mana?\n→ ungu tua\n'
      '● Target mana saja?\n→ PC',
    );
    expect(menu.options, ['Submit answers', 'Cancel']);
  });

  test('a trust prompt has no numbers', () {
    final menu = _menu(_trust)!;
    expect(menu.question, r'Accessing workspace: C:\work\my-app');
    expect(menu.reason, startsWith('Quick safety check'));
    expect(menu.reason, isNot(contains('Security guide')));
    expect(menu.permission, [Permission.deny, Permission.allow]);
    expect(menu.selected, 0);
    // The card shows it: none of it is a message in the chat.
    final t = Terminal(maxLines: 200)..resize(120, 30);
    t.write(_trust.join('\r\n'));
    expect(readScreen(t), isEmpty);
  });

  test('a Pi dialog: a wrapped option is one option', () {
    final menu = _menu([
      _rule,
      '',
      ' Deploy where?',
      '',
      '   Staging',
      ' → Production, which needs a very long explanation that does not fit',
      ' on one line',
      '   Nowhere',
      '',
      ' ↑↓ navigate  enter select  escape cancel',
      '',
      _rule,
    ])!;
    expect(menu.question, 'Deploy where?');
    expect(menu.options, [
      'Staging',
      'Production, which needs a very long explanation that does not fit '
          'on one line',
      'Nowhere',
    ]);
    expect(menu.selected, 1);
  });

  test('numbered prose and a sent message are no menu', () {
    expect(
      _menu([
        '❯ 1. Perbaiki build',
        '     yang gagal',
        '  2. Jalankan tes',
        '',
        '● Baik.',
        _rule,
        '❯ ',
        _rule,
      ]),
      isNull,
    );
  });

  testWidgets('tapping an option moves there and presses Enter', (
    tester,
  ) async {
    final pc = await _open(tester, _question);
    await tester.tap(find.text('Uji Skill'));
    expect(pc.keys, [
      ['\x1b[B', '\r'],
    ]);
  });

  testWidgets('an answer in own words goes to the text row', (tester) async {
    final pc = await _open(tester, _question);
    // The message box is that row.
    expect(find.text('Type something.'), findsNothing);
    expect(find.text('Chat about this'), findsNothing);
    expect(find.text('Atau tulis jawabanmu…'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'ungu\ntua');
    await tester.pump();
    await tester.tap(find.byTooltip('Kirim'));
    await tester.pump();
    expect(pc.keys.last, ['\x1b[B', '\x1b[B', 'ungu tua', '\r']);
    await _settle(tester);
  });

  testWidgets('a second tap waits until the cursor is seen to move', (
    tester,
  ) async {
    final pc = await _open(tester, _multiple);
    await tester.tap(find.text('PC'));
    await tester.tap(find.text('HP'));
    await tester.pump();
    expect(pc.keys, [
      ['\x1b[A', '\x1b[A', '\r'],
    ]);
    pc.show([
      for (final line in _multiple)
        line.startsWith('  1')
            ? '❯ 1. [ ] PC'
            : line.startsWith('❯')
            ? line.replaceFirst('❯', ' ')
            : line,
    ]);
    await _settle(tester);
    expect(pc.keys.last, ['\x1b[B', '\r']);
  });

  testWidgets('ticked options are sent with one button', (tester) async {
    final pc = await _open(tester, _multiple);
    await tester.tap(find.text('Kirim 1 pilihan'));
    expect(pc.keys, [
      ['\x1b[B', '\r'],
    ]);
  });

  testWidgets('a tap on a menu that is gone types nothing', (tester) async {
    final pc = await _open(tester, _question);
    pc.show(['● Done.', _rule, '❯ ', _rule]);
    // Arrived, but not drawn yet.
    await tester.pump();
    await tester.tap(find.text('Uji Skill'));
    expect(pc.keys, isEmpty);
    await _settle(tester);
    expect(find.byType(MenuCard), findsNothing);
  });

  testWidgets('a permission shows the whole command, not a tip', (
    tester,
  ) async {
    // Claude Code 2.1.334, recorded.
    final dashes = '╌' * 100;
    final pc = await _open(tester, [
      _rule,
      ' Bash command',
      ' Tip: auto mode handles these prompts for you',
      '',
      ' Create directory named satu',
      dashes,
      ' mkdir satu',
      ' rm -rf dua',
      dashes,
      ' Do you want to proceed?',
      ' ❯ 1. Yes',
      r'   2. Yes, and always allow access to D:\satu from this',
      '      project',
      '   3. Yes, and switch to auto mode · auto mode handles these prompts',
      '   4. No',
      '',
      ' Esc to cancel · Tab to amend',
    ]);
    expect(find.text('mkdir satu\nrm -rf dua'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(MenuCard),
        matching: find.text('Create directory named satu'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(MenuCard),
        matching: find.textContaining('Tip:'),
      ),
      findsNothing,
    );
    expect(
      find.text(r'Yes, and always allow access to D:\satu from this project'),
      findsOneWidget,
    );
    await tester.ensureVisible(find.text('Tolak'));
    await tester.pump();
    await tester.tap(find.text('Tolak'));
    await _settle(tester);
    expect(pc.keys.expand((k) => k).join(), '\x1b[B\x1b[B\x1b[B\r');
  });

  testWidgets('trusting a folder is one of two buttons', (tester) async {
    final pc = await _open(tester, _trust);
    expect(find.text('Percayai folder ini?'), findsOneWidget);
    expect(find.text(r'C:\work\my-app'), findsOneWidget);
    await tester.tap(find.text('Percayai'));
    expect(pc.keys, [
      ['\x1b[B', '\r'],
    ]);
  });

  testWidgets('a permission: deny, allow, and always as a quiet third', (
    tester,
  ) async {
    final pc = await _open(tester, [
      _rule,
      ' Bash command',
      '',
      '   cargo test --all',
      '   Run the tests',
      '',
      ' Do you want to proceed?',
      ' ❯ 1. Yes',
      "   2. Yes, and don't ask again for cargo test commands",
      '   3. No',
      '',
      ' Esc to cancel · Tab to amend',
    ]);
    expect(find.text('Izinkan perintah ini?'), findsOneWidget);
    expect(find.text('cargo test --all'), findsOneWidget);
    expect(find.text('Selalu izinkan cargo test'), findsOneWidget);
    await tester.tap(find.text('Tolak'));
    expect(pc.keys, [
      ['\x1b[B', '\x1b[B', '\r'],
    ]);
  });

  testWidgets('/usage is a card until Esc closes the panel', (tester) async {
    const box = ['● Hi.'];
    final pc = _Pc([...box, _rule, '❯ ', _rule]);
    addTearDown(pc.close);
    await tester.pumpWidget(
      BlocProvider<TerminalCubit>.value(
        value: pc,
        child: const MaterialApp(home: SessionScreen(id: 's1')),
      ),
    );
    await _settle(tester);
    await tester.enterText(find.byType(TextField), '/usage');
    await tester.pump();
    await tester.tap(find.byTooltip('Kirim'));
    await tester.pump();
    expect(pc.sent, ['/usage']);
    expect(find.text('Menunggu terminal…'), findsOneWidget);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 400)),
    );
    pc.show([
      '▔' * 60,
      '  Settings  Status   Config   Usage   Stats',
      '',
      '  Current session',
      '  ██████                          12% used',
      '  Resets 11:30am (Asia/Jakarta)',
      '',
      '  Skills                  % of usage',
      '  /dataviz                        2%',
    ]);
    await _settle(tester);
    expect(find.text('Pemakaian'), findsOneWidget);
    expect(find.text('12% terpakai'), findsOneWidget);
    expect(find.text('Direset 11:30am'), findsOneWidget);
    expect(find.text('/dataviz'), findsNothing);
    await tester.ensureVisible(find.text('Rincian'));
    await tester.pump();
    await tester.tap(find.text('Rincian'));
    await _settle(tester);
    expect(find.text('/dataviz'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('Tutup (Esc)'));
    await tester.pump();
    await tester.tap(find.byTooltip('Tutup (Esc)'));
    expect(pc.typed, ['\x1b']);
    pc.show([...box, _rule, '❯ ', _rule]);
    await _settle(tester);
    expect(find.text('Pemakaian'), findsNothing);
    expect(pc.typed, ['\x1b']);
  });

  testWidgets('in a multiple choice typing alone ticks the row', (
    tester,
  ) async {
    final pc = await _open(tester, _multiple);
    await tester.enterText(find.byType(TextField), 'ungu');
    await tester.pump();
    await tester.tap(find.byTooltip('Kirim'));
    await tester.pump();
    expect(pc.keys, [
      ['ungu'],
    ]);
    await _settle(tester);
  });
}
