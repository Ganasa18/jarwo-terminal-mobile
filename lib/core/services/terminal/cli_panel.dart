import 'dart:math';


/// What a CLI's own command (`/usage`) put on its screen, told apart from the
/// conversation and the input box around it, and read as things to draw. The
/// PC reads the same screens (cli-screen.ts, cli-blocks.ts): made from Claude
/// Code 2.1.334, Codex 0.179.0 and Pi 0.85.1.

const _panels = {
  'claude': {'usage', 'context', 'status', 'help'},
  'codex': {'usage', 'status'},
  'pi': {'session', 'hotkeys', 'changelog'},
};

/// The command of [message] when what it shows fits a card, or null.
String? panelCommand(String agent, String message) {
  final name = RegExp(r'^/([a-z]+)$').firstMatch(message.trim())?[1];
  if (name == null) return null;
  for (final MapEntry(key: id, value: names) in _panels.entries) {
    if (agent == id || agent.startsWith('$id-')) {
      return names.contains(name) ? name : null;
    }
  }
  return null;
}

/// A line across the screen; Claude and Pi may write a word in it.
final _rule = RegExp(r'^─{2,}.*─{10,}$');

/// The line Claude Code draws over its panel.
final _panelTop = RegExp(r'^▔{10,}$');

/// The row where the CLI's input box starts, or -1 when none is on screen.
int _boxTop(List<String> rows) {
  bool rule(int i) => _rule.hasMatch(rows[i].trim());
  var bottom = rows.length - 1;
  for (var below = 0; bottom >= 0 && !rule(bottom); bottom--) {
    if (rows[bottom].trim().isNotEmpty && ++below > 6) return -1;
  }
  for (var top = bottom - 1; top >= 0 && bottom - top <= 16; top--) {
    if (rule(top)) return top;
  }
  return -1;
}

/// Drops the least indent all lines share.
List<String> _outdent(List<String> lines) {
  final inked = lines.where((l) => l.trim().isNotEmpty);
  if (inked.isEmpty) return lines;
  final indent = inked.map((l) => l.length - l.trimLeft().length).reduce(min);
  return [for (final l in lines) l.length < indent ? '' : l.substring(indent)];
}

String _tidy(List<String> rows) {
  final lines = [
    for (final row in rows)
      _rule.hasMatch(row.trim()) || _panelTop.hasMatch(row.trim())
          ? ''
          : row.trimRight(),
  ];
  while (lines.isNotEmpty && lines.first.isEmpty) {
    lines.removeAt(0);
  }
  while (lines.isNotEmpty && lines.last.isEmpty) {
    lines.removeLast();
  }
  return _outdent(lines).join('\n').replaceAll(RegExp(r'\n{3,}'), '\n\n');
}

/// [before]: all rows when the command was sent; [rows]: all rows now, of
/// which the last from [view] on are on screen. Open: the panel took the
/// place of the CLI's input box, and keys go to it.
(bool open, String text) readPanel(
  List<String> before,
  List<String> rows,
  int view,
) {
  final box = _boxTop(rows), known = _boxTop(before);
  final open = box < 0;
  final end = open ? rows.length : box;
  final same = min(end, known < 0 ? before.length : known);
  var start = 0;
  while (start < same && rows[start] == before[start]) {
    start++;
  }
  // The CLI redrew everything: only what is on screen.
  if (open || start == 0) start = max(start, view);
  if (open) {
    final top = rows.lastIndexWhere((r) => _panelTop.hasMatch(r.trim()));
    if (top >= start) start = top + 1;
  }
  return (open, start >= end ? '' : _tidy(rows.sublist(start, end)));
}

/// A command sent from the phone, for as long as its card is shown.
class CliPanel {
  CliPanel(this.name, this._before);

  final String name;
  final List<String> _before;
  DateTime? _sentAt;
  bool _wasOpen = false;

  String text = '';

  /// It takes keys, and must be closed before the CLI takes a message.
  bool open = false;

  /// Closed in the CLI: the card goes too.
  bool closed = false;

  /// Nothing more to read: the lines were printed, or none came.
  bool settled = false;

  void sent(DateTime at) => _sentAt = at;

  /// Reads the screen again; true when the card changes.
  bool read(List<String> rows, int view, DateTime now) {
    final sentAt = _sentAt;
    if (sentAt == null || closed || settled) return false;
    final since = now.difference(sentAt);
    // The command list some CLIs show under the box is gone by then.
    if (since < const Duration(milliseconds: 350)) return false;
    final (isOpen, shown) = readPanel(_before, rows, view);
    if (_wasOpen && !isOpen) {
      open = false;
      return closed = true;
    }
    if (isOpen && shown.isNotEmpty) _wasOpen = true;
    if (!isOpen) settled = since > Duration(seconds: shown.isEmpty ? 8 : 3);
    final changed = shown != text || isOpen != open || settled;
    text = shown;
    open = isOpen;
    return changed;
  }
}

sealed class CliBlock {}

class CliMeter extends CliBlock {
  CliMeter(this.label, this.percent, {this.left = false, this.note = ''});

  final String label;
  final int percent;

  /// [percent] is what is left, not what is used.
  final bool left;

  /// When it resets, as the CLI writes it.
  String note;
}

class CliRows extends CliBlock {
  CliRows(this.rows);

  final List<(String, String)> rows;
}

class CliChoices extends CliBlock {
  CliChoices(this.choices);

  final List<({String name, String about, bool on})> choices;
}

enum CliTextKind { head, prose, columns }

class CliText extends CliBlock {
  CliText(this.kind, this.text);

  final CliTextKind kind;
  String text;
}

/// The CLI's own tabs, title and echo of the command: the card has a title.
final _chrome = RegExp(
  r'^(?:(?:Settings\s+Status|Help\s+General|Overview\s+Configuration)\b.*'
  r'|>_ .*|[❯›>]\s*/\S+)$',
);
final _hint = RegExp(
  r'\besc\b.*\b(?:close|back|cancel|skip)\b',
  caseSensitive: false,
);

/// Claude's drawing of the context, left of its numbers.
final _grid = RegExp(r'^(?:[⛀⛁⛂⛶⛝]\s+){5,}(?:[⛀⛁⛂⛶⛝]$)?');
final _gridOnly = RegExp(r'^[⛀⛁⛂⛶⛝\s]+$');
final _bar = RegExp(r'^[█▉▊▋▌▍▎▏░▒▓\s]*\s(\d+)% (used|left)$');
final _limit = RegExp(
  r'^(\S[^:]*):\s+\[[^\]]*\]\s+(\d+)% (used|left)(?:\s+\((.+)\))?$',
);
final _context = RegExp(r'^([\d.]+[kM]?/[\d.]+[kM]?) tokens \((\d+)%\)$');
final _choice = RegExp(r'^([›❯→])?\s*\d\.\s+(\S.*)$');
final _row = RegExp(r'^(\S[^:]{0,27}):\s+(\S.*)$');
final _share = RegExp(r'^(\S.*?)\s{3,}(\d+%|% of usage)$');
final _point = RegExp(r'^(\d+%)\s{2,}(\S.*)$');
final _columns = RegExp(r'\S\s{3,}\S');
final _resets = RegExp(r'^resets?\s+', caseSensitive: false);

String _when(String text) => text
    .replaceFirst(_resets, '')
    .replaceFirst(RegExp(r'\s*\([A-Z]\w+/[\w/]+\)$'), '');

/// [text] as blocks, and whether the CLI has more than fits its screen.
(List<CliBlock>, bool more) cliBlocks(String text) {
  final blocks = <CliBlock>[];
  final lines = <String>[];
  var more = false;
  for (final raw in text.split('\n')) {
    final line = raw
        .replaceFirstMapped(RegExp(r'^(\s*)⎿'), (m) => '${m[1]} ')
        .trimRight();
    final words = line.trim();
    if (words == '↓' || words == '↑') {
      more = true;
    } else if (!_chrome.hasMatch(words) && !_hint.hasMatch(words)) {
      lines.add(line);
    }
  }
  final chosen = lines.any((l) => _choice.firstMatch(l.trim())?[1] != null);
  var blank = true;
  for (final (i, line) in lines.indexed) {
    final words = line
        .trim()
        .replaceFirst(_grid, '')
        .replaceFirst(RegExp(r'^[⛀⛁⛂⛶⛝]\s+'), '');
    if (words.isEmpty || _gridOnly.hasMatch(words)) {
      // The drawing beside Claude's list is no gap in it.
      blank = blank || line.trim().isEmpty;
      continue;
    }
    final gap = blank;
    blank = false;
    final last = blocks.lastOrNull;
    // The block this line may go on.
    final open = gap ? null : last;
    final limit = _limit.firstMatch(words);
    final bar = _bar.firstMatch(line) ?? _bar.firstMatch(' $words');
    final context = _context.firstMatch(words);
    final choice = chosen ? _choice.firstMatch(words) : null;
    final row =
        _point.firstMatch(words) ??
        _share.firstMatch(words) ??
        _row.firstMatch(words);
    if (limit != null) {
      blocks.add(
        CliMeter(
          limit[1]!,
          int.parse(limit[2]!),
          left: limit[3] == 'left',
          note: _when(limit[4] ?? ''),
        ),
      );
    } else if (bar != null) {
      var label = '';
      if (open is CliText && open.kind != CliTextKind.columns) {
        label = open.text;
        blocks.removeLast();
      }
      blocks.add(CliMeter(label, int.parse(bar[1]!), left: bar[2] == 'left'));
    } else if (context != null) {
      blocks.add(CliMeter(context[1]!, int.parse(context[2]!)));
    } else if (open is CliMeter && _resets.hasMatch(words)) {
      open.note = _when(words);
    } else if (choice != null) {
      final parts = choice[2]!.split(RegExp(r'\s{2,}'));
      final option = (
        name: parts.first,
        about: parts.skip(1).join(' '),
        on: choice[1] != null,
      );
      if (last is CliChoices) {
        last.choices.add(option);
      } else {
        blocks.add(CliChoices([option]));
      }
    } else if (row != null) {
      if (open is CliRows) {
        open.rows.add((row[1]!, row[2]!));
      } else {
        blocks.add(CliRows([(row[1]!, row[2]!)]));
      }
    } else if (open is CliRows && line.startsWith('    ')) {
      final (name, value) = open.rows.removeLast();
      open.rows.add((name, '$value $words'));
    } else if (open is CliText && open.kind == CliTextKind.columns) {
      open.text += '\n$line';
    } else if (_columns.hasMatch(words)) {
      // Columns only read right in the CLI's own spacing.
      blocks.add(CliText(CliTextKind.columns, line));
    } else if (gap &&
        words.length <= 40 &&
        !RegExp(r'[.!]$').hasMatch(words) &&
        i + 1 < lines.length &&
        lines[i + 1].trim().isNotEmpty) {
      blocks.add(CliText(CliTextKind.head, words));
    } else if (open is CliText && open.kind == CliTextKind.prose) {
      // A line that filled the screen's width goes on in the next one.
      final before = open.text.split('\n').last;
      open.text += '${before.length > 70 ? ' ' : '\n'}$words';
    } else {
      blocks.add(CliText(CliTextKind.prose, words));
    }
  }
  for (final block in blocks) {
    if (block is CliText && block.kind == CliTextKind.columns) {
      block.text = _outdent(block.text.split('\n')).join('\n');
    }
  }
  return (blocks, more);
}
