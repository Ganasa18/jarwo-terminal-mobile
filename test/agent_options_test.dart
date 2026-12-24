import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/domain/credentials.dart';
import 'package:jarwo_terminal_mobile/modules/sessions/controllers/screen_reader.dart';
import 'package:jarwo_terminal_mobile/modules/sessions/controllers/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/modules/sessions/views/session_page.dart';
import 'package:jarwo_terminal_mobile/modules/sessions/views/widgets/menu_card.dart';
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

class _NoCredentials implements CredentialStore {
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
      state.copy(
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
      ),
    );
  }

  final List<String> lines;
  final keys = <List<String>>[];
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
  Future<Json> request(
    String type, [
    Json params = const {},
    Duration timeout = const Duration(seconds: 30),
  ]) async => {'source': 'jsonl', 'version': '1', 'items': <Json>[]};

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
      child: const MaterialApp(home: SessionPage(id: 's1')),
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
    await tester.tap(find.text('2. Uji Skill'));
    expect(pc.keys, [
      ['\x1b[B', '\r'],
    ]);
  });

  testWidgets('an answer in own words is typed before Enter', (tester) async {
    final pc = await _open(tester, _question);
    await tester.ensureVisible(find.text('3. Type something.'));
    await tester.tap(find.text('3. Type something.'));
    // No Enter: on an empty row it drops the question.
    expect(pc.keys, [
      ['\x1b[B', '\x1b[B'],
    ]);
    pc.show([
      for (final line in _question)
        line.startsWith('❯ 1')
            ? line.replaceFirst('❯', ' ')
            : line.startsWith('  3')
            ? line.replaceFirst(' ', '❯')
            : line,
    ]);
    await _settle(tester);
    expect(find.text('Tulis jawabanmu…'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'ungu\ntua');
    await tester.pump();
    await tester.tap(find.byTooltip('Kirim'));
    await tester.pump();
    expect(pc.keys.last, ['ungu tua', '\r']);
    await _settle(tester);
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
