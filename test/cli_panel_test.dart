import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/modules/sessions/controllers/cli_panel.dart';

final _rule = '─' * 60;

/// Blocks as plain words, to compare.
List<String> _read(List<String> lines) => [
  for (final block in cliBlocks(lines.join('\n')).$1)
    switch (block) {
      CliMeter(:final label, :final percent, :final left, :final note) =>
        'meter $label|$percent|${left ? 'left' : 'used'}|$note',
      CliRows(:final rows) => 'rows ${rows.join()}',
      CliChoices(:final choices) =>
        'choices ${[for (final c in choices) '${c.on ? '>' : ''}${c.name}=${c.about}'].join(', ')}',
      CliText(:final kind, :final text) => '${kind.name} $text',
    },
];

void main() {
  test('only commands whose output fits a card', () {
    expect(panelCommand('claude', '/usage'), 'usage');
    expect(panelCommand('claude-work', ' /context '), 'context');
    expect(panelCommand('codex', '/context'), isNull);
    expect(panelCommand('claude', '/config'), isNull);
    expect(panelCommand('claude', '/usage now'), isNull);
    expect(panelCommand('opencode', '/usage'), isNull);
  });

  test("Claude's /usage: limits first, its tabs left out", () {
    final lines = [
      'Settings  Status   Config   Usage   Stats',
      '',
      'Current session',
      '██████                          12% used',
      'Resets 11:30am (Asia/Jakarta)',
      '',
      'Last 24h · shares overlap',
      '82%  Start fresh when you switch tasks',
      '18%  Check which models your subagents use · not',
      '     only subagents',
      '',
      'Skills                  % of usage',
      '/dataviz                        2%',
      '',
      '                                 ↓',
    ];
    expect(_read(lines), [
      'meter Current session|12|used|11:30am',
      'head Last 24h · shares overlap',
      'rows (82%, Start fresh when you switch tasks)'
          '(18%, Check which models your subagents use · not only subagents)',
      'rows (Skills, % of usage)(/dataviz, 2%)',
    ]);
    expect(cliBlocks(lines.join('\n')).$2, isTrue);
  });

  test("Codex's /status and /usage", () {
    expect(
      _read([
        '>_ Session status                       v0.179.0',
        '',
        ' Overview   Configuration   Session',
        '',
        'Model:               GPT-6.3-Astra (reasoning medium)',
        '',
        '5h limit:            [███████████████████░] 96% left (resets 12:12)',
        '',
        '←/→ tabs · ↑/↓/j/k select · c copy all · esc close',
      ]),
      [
        'rows (Model, GPT-6.3-Astra (reasoning medium))',
        'meter 5h limit|96|left|12:12',
      ],
    );
    expect(
      _read([
        '› 1. View analytics    Usage history',
        '  2. Redeem reset      Check availability',
        '',
        '  enter open · esc back',
      ]),
      [
        'choices >View analytics=Usage history, Redeem reset=Check availability',
      ],
    );
  });

  test("Claude's /context loses its drawing, not its numbers", () {
    expect(
      _read([
        '  ⎿  Context usage',
        '     ⛁ ⛁ ⛁ ⛁ ⛁ ⛁ ⛁ ⛁ ⛀ ⛀   claude-opus-5-6',
        '     ⛁ ⛁ ⛁ ⛁ ⛶ ⛶ ⛶ ⛶ ⛶ ⛶   50.2k/400k tokens (13%)',
        '     ⛶ ⛶ ⛶ ⛶ ⛶ ⛶ ⛶ ⛶ ⛶ ⛶',
        '     ⛶ ⛶ ⛶ ⛶ ⛶ ⛶ ⛶ ⛶ ⛶ ⛶   ⛁ System prompt: 3.2k (0.8%)',
        '                           ⛶ Free space: 316.8k (79%)',
      ]).skip(2),
      [
        'meter 50.2k/400k|13|used|',
        'rows (System prompt, 3.2k (0.8%))(Free space, 316.8k (79%))',
      ],
    );
  });

  test('a panel is followed until the input box is back', () {
    final box = ['● Hi.', _rule, '❯', _rule];
    final sent = DateTime(2026);
    DateTime at(int ms) => sent.add(Duration(milliseconds: ms));
    final panel = CliPanel('usage', box)..sent(sent);
    final open = ['● Hi.', '▔' * 60, '  Current session', '  0% used'];
    expect(panel.read(open, 0, at(100)), isFalse);
    expect(panel.read(open, 0, at(400)), isTrue);
    expect(panel.open, isTrue);
    expect(panel.text, 'Current session\n0% used');
    expect(panel.read(open, 0, at(500)), isFalse);
    expect(panel.read(box, 0, at(9000)), isTrue);
    expect(panel.closed, isTrue);
    expect(panel.open, isFalse);
  });

  test('printed lines stay, and later ones are not taken for them', () {
    final sent = DateTime(2026);
    final panel = CliPanel('context', ['● Hi.', _rule, '❯', _rule])..sent(sent);
    final printed = ['● Hi.', '  Free space: 3k', _rule, '❯', _rule];
    expect(
      panel.read(printed, 0, sent.add(const Duration(milliseconds: 400))),
      isTrue,
    );
    expect(panel.open, isFalse);
    expect(panel.text, 'Free space: 3k');
    panel.read(printed, 0, sent.add(const Duration(seconds: 4)));
    expect(panel.settled, isTrue);
    expect(
      panel.read(
        [...printed.take(2), '● More', _rule, '❯', _rule],
        0,
        sent.add(const Duration(seconds: 5)),
      ),
      isFalse,
    );
  });
}
