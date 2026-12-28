import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/core/services/terminal/screen_reader.dart';
import 'package:test/test.dart';
import 'package:xterm/xterm.dart';

Terminal _screen(List<String> lines) {
  final t = Terminal(maxLines: 200)..resize(120, 30);
  t.write(lines.join('\r\n'));
  return t;
}

void main() {
  test('Codex folded completion ends the prompt and hides terminal chrome', () {
    final terminal = _screen([
      '› _ OpenAI Codex (v0.179.0) D:/work',
      'Local ctrl+x b cycle',
      '› kirim ke jarwo mobile',
      '  ▸ Worked for 1m 45s • 06:39',
      '  Sudah saya kirim 2 PNG.',
      '  ⚠️ weekly limit: 20% left · /status',
    ]);
    expect(readScreenInfo(terminal).completedTurn, 'Worked for 1m 45s • 06:39');
    expect(readScreen(terminal).map((row) => (row.kind, row.text)), [
      (ChatKind.user, 'kirim ke jarwo mobile'),
      (ChatKind.agent, 'Sudah saya kirim 2 PNG.'),
    ]);
  });

  test('Codex lines wrapped under a bullet stay one paragraph', () {
    final terminal = _screen([
      '› ringkas',
      '',
      '• Chat ringkas — pesan panjang dilipat menjadi tiga baris, dengan tombol Baca',
      '  lengkap.',
      '',
      '  - Mode baca — layar penuh, ukuran teks bisa diatur, tersedia pencarian dan',
      '    salin.',
      '  - Perubahan file',
    ]);
    expect(readScreen(terminal).map((row) => (row.kind, row.text)), [
      (ChatKind.user, 'ringkas'),
      (
        ChatKind.agent,
        'Chat ringkas — pesan panjang dilipat menjadi tiga baris, dengan '
            'tombol Baca lengkap.',
      ),
      (
        ChatKind.agent,
        '- Mode baca — layar penuh, ukuran teks bisa diatur, tersedia '
            'pencarian dan salin.\n- Perubahan file',
      ),
    ]);
  });

  test('a screen row confirms a sent prompt by its whole text or its end', () {
    expect(screenShowsPrompt('cek\nlagi', 'cek lagi'), isTrue);
    expect(screenShowsPrompt('cek', 'cek lagi'), isFalse);
    final long = 'kata ' * 100;
    expect(screenShowsPrompt('…${long.substring(200)}', long), isTrue);
  });

  test('prompt echo survives host wrapping and collapsed large pastes', () {
    final wrapped = Terminal()..resize(20, 10);
    wrapped.write('› pesan yang panjang sekali dari HP');
    expect(
      promptIsVisible(wrapped, 'pesan yang panjang sekali dari HP'),
      isTrue,
    );
    expect(promptIsVisible(wrapped, 'pesan belum sampai'), isFalse);
    final collapsed = _screen(['› [Pasted Content 1500 chars]']);
    expect(promptIsVisible(collapsed, 'long message' * 100), isTrue);
    final claude = _screen(['❯ [Pasted text #1 +25 lines]']);
    expect(promptIsVisible(claude, 'multiline\n' * 25), isTrue);
  });

  test('a message taller than the screen counts once its end is shown', () {
    final words = List.generate(400, (i) => 'kata$i').join(' ');
    final tall = Terminal()..resize(40, 10);
    tall.write('› $words');
    expect(promptIsVisible(tall, words), isTrue);
    final partial = Terminal()..resize(40, 10);
    partial.write('› ${words.substring(0, words.length ~/ 2)}');
    expect(promptIsVisible(partial, words), isFalse);
  });

  test('an earlier message is not mistaken for the current prompt echo', () {
    final history = _screen([
      '› pesan yang sama',
      'Balasan sebelumnya.',
      '› Ask Codex to do anything',
    ]);
    expect(promptIsVisible(history, 'pesan yang sama'), isFalse);
  });

  test('phone keyboard Enter reaches the CLI as a terminal Enter', () {
    expect(keyboardInput('\n'), '\r');
    expect(keyboardInput('ok\r\n'), 'ok\r');
    expect(keyboardInput('\x1b[A'), '\x1b[A');
  });

  test('transcript items skip CLI markers and keep tool results', () {
    final items = transcriptItems({
      'items': [
        {'k': 'user', 'text': 'cek build'},
        {
          'k': 'tool',
          'name': 'bash',
          'text': '{"command":"flutter build"}',
          'result': 'ok',
        },
        {'k': 'agent', 'text': '<turn_aborted>\nstop'},
        {'k': 'agent', 'text': 'Selesai.'},
      ],
    });
    expect(items.map((i) => i.kind), [
      ChatKind.user,
      ChatKind.tool,
      ChatKind.agent,
    ]);
    expect(items[1].result, 'ok');
  });

  test('transcript hides Codex collaboration envelopes', () {
    const header = 'Task name: /root\r\nSender: /root/pipeline_review\r\n';
    final items = transcriptItems({
      'items': [
        {'k': 'agent', 'text': 'Message Type: MESSAGE\r\n${header}Payload:'},
        {
          'k': 'agent',
          'text':
              'Message Type: FINAL_ANSWER\n'
              'Task name: /root\nSender: /root/pipeline_review\n'
              'Payload:\nInternal review result.',
        },
        {'k': 'agent', 'text': 'Message Type: a regular explanation'},
        {'k': 'agent', 'text': 'Perbaikan selesai.'},
      ],
    });
    expect(items.map((item) => item.text), [
      'Message Type: a regular explanation',
      'Perbaikan selesai.',
    ]);
  });

  test(
    'transcript removes terminal replies and keeps messages and attachments',
    () {
      const replies = r'[?1;2c]10;rgb:d6d6/d6d6/dede\]11;rgb:0b0b/0b0b/0e0e\';
      const escaped =
          '\x1b[?1;2c\x1b]10;rgb:d6d6/d6d6/dede\x1b\\'
          '\x1b]11;rgb:0b0b/0b0b/0e0e\x07';
      const path = r'D:\Pictures\screenshot.jpg';
      final items = transcriptItems({
        'items': [
          {'k': 'agent', 'text': escaped},
          {'k': 'user', 'text': '$replies${attachmentText(path)}\n$replies'},
          {'k': 'user', 'text': 'Cek ${replies}hasil build.'},
          {'k': 'agent', 'text': 'Sudah dicek.$escaped'},
        ],
      });
      expect(items, hasLength(3));
      expect(items[0].images, [path]);
      expect(items[1].text, 'Cek hasil build.');
      expect(items[2].text, 'Sudah dicek.');
    },
  );

  test('screen-based chat discards echoed terminal replies', () {
    const replies = r'[?1;2c]10;rgb:d6d6/d6d6/dede\]11;rgb:0b0b/0b0b/0e0e\';
    final items = readScreen(
      _screen(['› ${replies}Lanjut', replies, '• Sudah diperbaiki.']),
    );
    expect(items.map((item) => item.text), ['Lanjut', 'Sudah diperbaiki.']);
    expect(promptIsVisible(_screen(['› Lan${replies}jut']), 'Lanjut'), isTrue);
    expect(promptIsVisible(_screen(['› $replies']), replies), isFalse);
  });

  test('tool summaries and group labels read like Claude mobile', () {
    final read = ChatItem(
      ChatKind.tool,
      r'{"path":"D:\\a\\lib\\x.dart"}',
      name: 'read',
    );
    final run = ChatItem(ChatKind.tool, '{"command":"ls -la"}', name: 'Bash');
    final edit = ChatItem(
      ChatKind.tool,
      '{"file_path":"lib/a.dart","old_string":"a","new_string":"b"}',
      name: 'Edit',
    );
    expect(summarizeTool(read.name, read.text).line, 'Read lib/x.dart');
    expect(summarizeTool(run.name, run.text).line, 'Ran ls -la');
    expect(
      groupLabel([run, read, run, edit]),
      'Ran 2 commands, read 1 file, edited 1 file',
    );
    final codex = summarizeTool(
      'exec',
      r'text(await tools.exec_command({cmd:"git status"}))',
    );
    expect(codex.line, 'Ran git status');
  });

  test('attachments are split from the words and found in tool steps', () {
    final user = ChatItem(
      ChatKind.user,
      'lihat ini\n\n${attachmentText(r'D:\p\.jarwo\attachments\1-a.jpg')}',
    );
    expect(user.words, 'lihat ini');
    expect(user.images, [r'D:\p\.jarwo\attachments\1-a.jpg']);
    final shot = ChatItem(
      ChatKind.tool,
      r'{"file_path":"C:\\tmp\\shot.png"}',
      name: 'Read',
    );
    expect(toolImages(shot), [r'C:\tmp\shot.png']);
    final bash = ChatItem(
      ChatKind.tool,
      r'{"command":"cp a.png b.png"}',
      name: 'Bash',
    );
    expect(toolImages(bash), isEmpty);
  });

  test('Pi chrome becomes status and chips, not conversation', () {
    final t = _screen([
      '  Penyebabnya tree-shaking ikon.',
      '',
      ' Elapsed 132.2s',
      '── ⁚ Working ────────────────────────────────────',
      '',
      r'C:\work\jarwo-terminal-mobile (main)',
      '↑167k ↓32k R4.5M CH99.4% \$3.113 (sub) 58.9%/272k (auto)',
      '(openai-codex) gpt-5.6-sol • high',
      'Jev OFF skills:antislop',
    ]);
    final info = readScreenInfo(t);
    expect(info.status, 'Working');
    expect(info.elapsed, '2m 12s');
    expect(info.model, 'gpt-5.6-sol • high');
    expect(info.context, 'konteks 58.9%');
    final items = readScreen(t);
    expect(items.map((i) => i.text), ['Penyebabnya tree-shaking ikon.']);
  });

  test('a numbered CLI menu is read with its cursor', () {
    final t = _screen([
      ' Do you want to proceed?',
      ' ❯ 1. Yes',
      '   2. Yes, and don\'t ask again for cargo test',
      '   3. No, and tell Claude what to do differently (esc)',
    ]);
    final menu = readScreenInfo(t).menu!;
    expect(menu.question, 'Do you want to proceed?');
    expect(menu.options.length, 3);
    expect(menu.selected, 0);
  });

  test('Pi approval gate: key prompt becomes a menu that types keys', () {
    final rule = '─' * 60;
    final t = _screen([
      'Approve bash?',
      '5 lines',
      rule,
      'Allow tool: bash?',
      '',
      '{',
      '  "command": "env | grep -i \\"^PI_\\" | sort"',
      '}',
      rule,
      '↑/↓ scroll • PageUp/PageDown jump • Ctrl+u/Ctrl+d jump • '
          'y/Enter approve • n/Esc reject',
      r'C:\work\project',
    ]);
    final menu = readScreenInfo(t).menu!;
    expect(menu.question, 'Approve bash?');
    expect(menu.options, ['Approve (y/Enter)', 'Reject (n/Esc)']);
    expect(menu.keys, ['y', 'n']);
    expect(menu.command, r'env | grep -i "^PI_" | sort');
    expect(menu.permission, [Permission.allow, Permission.deny]);
  });

  test('Pi approval gate at 80 columns: help cut, diff scrolled', () {
    final rule = '─' * 80;
    final t = _screen([
      'Approve edit?',
      'Lines 1-18/42',
      rule,
      'Allow tool: edit?',
      '',
      r'File: C:\work\app\lib\main.dart',
      'Changes: +2 / -1',
      '-  12 | final a = 1;',
      '+  12 | final a = 2;',
      rule,
      '↑/↓ scroll • PageUp/PageDown jump • Ctrl+u/Ctrl+d jump • y/Enter approve •',
      r'C:\work\app (main)',
      '↑5.9k \$0.000 (sub) 2.3%/256k (auto)',
    ]);
    final menu = readScreenInfo(t).menu!;
    expect(menu.question, 'Approve edit?');
    expect(menu.keys, ['y', 'n']);
    expect(menu.permission, [Permission.allow, Permission.deny]);
  });

  test('a finished Pi gate left without its help line is no menu', () {
    final rule = '─' * 80;
    final t = _screen(['Approve bash?', '5 lines', rule, 'x', rule, 'done.']);
    expect(readScreenInfo(t).menu, isNull);
  });

  test('permission answers: Claude menu yes, always, no; pickers are not', () {
    const claude = ScreenMenu('Do you want to proceed?', [
      'Yes',
      "Yes, and don't ask again for cargo test",
      'No, and tell Claude what to do differently (esc)',
    ], 0);
    expect(claude.permission, [
      Permission.allow,
      Permission.always,
      Permission.deny,
    ]);
    const picker = ScreenMenu('Select model', [
      'Default (recommended)',
      'Opus',
      'Haiku',
    ], 0);
    expect(picker.permission, isNull);
  });

  test('Pi model picker: arrow cursor list becomes a model menu', () {
    final t = _screen([
      'Only showing models from configured providers.',
      '> ',
      '',
      '→ ✓ mai-code-1.1-flash [github-copilot]',
      '    gpt-5.6-sol [openai-codex] · default',
      '    deepseek-v4-flash [deepseek]',
      '  (1/66)',
      '',
      '  Model Name: MAI-Code-1.1-Flash',
      '',
      '  Enter to select · Ctrl+S to set as default',
    ]);
    final menu = readScreenInfo(t).menu!;
    expect(menu.question, 'Select model');
    expect(menu.selected, 0);
    expect(menu.options, [
      '✓ mai-code-1.1-flash (github-copilot)',
      'gpt-5.6-sol (openai-codex) · default',
      'deepseek-v4-flash (deepseek)',
    ]);
    expect(menu.permission, isNull);
  });

  test('prose with an arrow and no Enter hint is no menu', () {
    final t = _screen(['→ first step', 'then the second', '', 'done.']);
    expect(readScreenInfo(t).menu, isNull);
  });

  test('Pi footer: model after the token counts', () {
    final t = _screen([
      r'↑5.9k $0.000 (sub) 2.3%/256k (auto)   (github-copilot) mai-code-1.1-flash • high',
    ]);
    expect(readScreenInfo(t).model, 'mai-code-1.1-flash • high');
  });

  test('Codex: model from the header box and the footer', () {
    expect(
      readScreenInfo(
        _screen(['│ model:     gpt-5.6-sol high   /model to change │']),
      ).model,
      'gpt-5.6-sol high',
    );
    expect(
      readScreenInfo(
        _screen(['gpt-5.6-sol medium · 58% context left · ~/dev/app']),
      ).model,
      'gpt-5.6-sol medium',
    );
  });

  test('Claude banner names the model and effort', () {
    final t = _screen([
      ' ▐▛███▜▌   Claude Code v2.1.310',
      '▝▜█████▛▘  Opus 5.5 with medium effort · Claude Pro',
    ]);
    expect(readScreenInfo(t).model, 'Opus 5.5 Medium');
  });

  test('Claude screen: cursor-moved spaces, banner and unsent input box', () {
    final rule = '─' * 60;
    final t = _screen([
      ' ▐▛███▜▌   Claude Code v2.1.310',
      '▝▜█████▛▘  Opus 5.5 with medium effort · Claude Pro',
      r'  ▘▘ ▝▝    C:\work\jarwo-terminal-mobile',
      '',
      '❯ perbaiki\x1b[1Ctampilan\x1b[1Cini',
      '  baris dua',
      '',
      '● Siap,\x1b[1Csaya\x1b[1Ccek.',
      '',
      rule,
      '❯ draft\x1b[1Cbelum\x1b[1Cterkirim',
      rule,
      '  ⏵⏵ auto mode on (shift+tab to cycle)',
    ]);
    final items = readScreen(t);
    expect(items.map((i) => (i.kind, i.text)), [
      (ChatKind.user, 'perbaiki tampilan ini baris dua'),
      (ChatKind.agent, 'Siap, saya cek.'),
    ]);
  });

  test('Pi model picker keeps its filter and count', () {
    final menu = readScreenInfo(
      _screen([
        '> gpt',
        '',
        '→ gpt-5.6-sol [openai-codex] · default',
        '    gpt-5.3-codex [github-copilot]',
        '  (1/7)',
        '  Enter to select · Ctrl+S to set as default',
      ]),
    ).menu!;
    expect(menu.search, 'gpt');
    expect(menu.total, 7);
    expect(menu.numbered, isFalse);
  });

  test("Claude's effort label on the prompt border is no work status", () {
    final info = readScreenInfo(
      _screen([
        ' Opus 5.5 · Claude Max',
        '${'─' * 60} ◐ medium · /effort ──',
        '> ',
        '────────────────────────────────────────────────',
      ]),
    );
    expect(info.status, isEmpty);
    expect(info.model, 'Opus 5.5 Medium');
  });

  test('OpenCode tool input (camelCase) is summarized like the others', () {
    expect(
      summarizeTool(
        'edit',
        '{"filePath":"C:/work/app/lib/main.dart","oldString":"a","newString":"b"}',
      ).line,
      'Edited lib/main.dart',
    );
    expect(
      summarizeTool('bash', '{"command":"flutter test"}').line,
      'Ran flutter test',
    );
  });
}
