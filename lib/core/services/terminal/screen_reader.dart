import 'dart:math';

import 'package:xterm/xterm.dart';

import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/core/services/terminal/pi_gate.dart';

/// Columns of the local emulator: the most Buddy accepts for a PTY. Being
/// wider than the PC only leaves blank cells, while a narrower grid wraps
/// ConPTY's absolutely positioned repaints into garbage.
const hostCols = 400;

/// The phone keyboard's Enter, as a terminal sends it. Android's IME types
/// `\n` (LF), which Codex and Claude read as a new line in their prompt, so
/// the message stayed there unsent; a real terminal sends `\r` for Enter.
String keyboardInput(String data) =>
    data.replaceAll('\r\n', '\r').replaceAll('\n', '\r');

/// The host has painted the pasted prompt. Whitespace can wrap at arbitrary
/// columns; large pastes may instead appear as a CLI's collapsed paste marker.
bool promptIsVisible(Terminal terminal, String message) {
  final lines = terminal.buffer.lines;
  var from = max(0, lines.length - terminal.viewHeight);
  // Earlier turns can contain the same words. Only the latest prompt counts.
  // Continuation lines are indented, unlike the CLI's own prompt marker.
  final prompt = RegExp(r'^ {0,1}[›❯>](?:\s|$)');
  for (var i = lines.length - 1; i >= from; i--) {
    if (prompt.hasMatch(_cells(lines[i], 0, lines[i].getTrimmedLength()))) {
      from = i;
      break;
    }
  }
  final visible = [
    for (var i = from; i < lines.length; i++) _lineText(lines[i]),
  ].join('\n');
  String compact(String value) =>
      stripTerminalReplies(value).replaceAll(RegExp(r'\s+'), '');
  final expected = compact(message);
  if (expected.isEmpty) return false;
  final shown = compact(visible);
  // A message taller than the screen has its start scrolled out of view:
  // its end, which the host paints last, is the proof.
  const tail = 160;
  return shown.contains(expected) ||
      expected.length > tail &&
          shown.contains(expected.substring(expected.length - tail)) ||
      RegExp(
        r'\[Pasted (?:Content|text)[^\]\n]*\]',
        caseSensitive: false,
      ).hasMatch(visible);
}

/// A user row read off the screen is [payload] sent from the phone. A
/// message taller than the screen is known by its end.
bool screenShowsPrompt(String row, String payload) {
  String compact(String value) =>
      stripTerminalReplies(value).replaceAll(RegExp(r'\s+'), '');
  final shown = compact(row), expected = compact(payload);
  if (expected.isEmpty) return false;
  const tail = 160;
  return shown == expected ||
      expected.length > tail &&
          shown.contains(expected.substring(expected.length - tail));
}

/// Rows used until the stream reveals the PC's own count.
const fallbackRows = 24;

/// Widest content currently on screen, i.e. the PC's width in practice.
int usedColumns(Terminal terminal, {int scan = 400}) {
  final lines = terminal.buffer.lines;
  var widest = 0;
  for (var i = max(0, lines.length - scan); i < lines.length; i++) {
    widest = max(widest, lines[i].getTrimmedLength());
  }
  return widest;
}

/// A menu the CLI is showing (permission prompts, pickers): numbered and
/// answered by moving the cursor, or a key prompt such as Pi's approval gate
/// (`y/Enter approve • n/Esc reject`), answered by pressing [keys].
class ScreenMenu {
  const ScreenMenu(
    this.question,
    this.options,
    this.selected, {
    this.keys,
    this.command = '',
    this.reason = '',
    this.tool = '',
    this.effort = '',
    this.numbered = true,
    this.search,
    this.total = 0,
    this.multiple = false,
  });

  final String question;
  final List<String> options;

  /// The CLI shows numbers before the options (Claude Code's menus do,
  /// Pi's model list does not).
  final bool numbered;

  /// What is typed in the list's filter, or null when it has none; the list
  /// shows [options] of [total].
  final String? search;
  final int total;

  /// Enter ticks an option (`☑`/`☐`); the `Submit` row sends them.
  final bool multiple;

  /// The cursor is on the row that takes an answer in the owner's words.
  bool get typing => isTyped(selected);

  /// Option [index] is that row. Enter on it while it is empty makes
  /// Claude Code drop the whole question.
  bool isTyped(int index) =>
      RegExp(r'^(?:[☐☑] )?Type something\.?$').hasMatch(options[index]);

  /// The row that takes the owner's words, or -1.
  int get typedRow =>
      [for (var i = 0; i < options.length; i++) isTyped(i)].indexOf(true);

  /// The same question, wherever its cursor and ticks are now.
  bool same(ScreenMenu other) {
    String key(ScreenMenu m) =>
        [m.question, m.command, ...m.options].join('\n').replaceAll('☑', '☐');
    return key(this) == key(other);
  }

  /// The command a permission prompt asks about, when the screen shows one,
  /// the line the CLI gives as its reason, and the tool's title (`Bash`).
  final String command, reason, tool;

  /// The effort a model picker shows (`Medium`), changed with ←/→.
  final String effort;

  /// Index the CLI's cursor is on; answering moves from here.
  final int selected;

  /// What to type for each option, when the prompt takes keys.
  final List<String>? keys;

  /// Each option as a permission answer, or null when this is no permission
  /// prompt (a model picker, a question with its own answers).
  List<Permission>? get permission {
    final kinds = [for (final option in options) _permission(option)];
    return kinds.contains(null) ||
            !kinds.contains(Permission.allow) ||
            !kinds.contains(Permission.deny)
        ? null
        : kinds.cast<Permission>();
  }
}

enum Permission { allow, always, deny }

Permission? _permission(String option) {
  final text = option.toLowerCase();
  if (RegExp(
    r"don't ask|do not ask|always|for this session|allow all",
  ).hasMatch(text)) {
    return Permission.always;
  }
  if (RegExp(r'^(no|reject|deny|decline|cancel)\b').hasMatch(text)) {
    return Permission.deny;
  }
  if (RegExp(r'^(yes|approve|allow|accept|proceed|confirm)\b').hasMatch(text)) {
    return Permission.allow;
  }
  return null;
}

/// What the CLI's own chrome says, read off the visible screen. Anything not
/// found stays empty: nothing is guessed.
class ScreenInfo {
  const ScreenInfo({
    this.status = '',
    this.elapsed = '',
    this.model = '',
    this.context = '',
    this.contextEnglish = '',
    this.completedTurn = '',
    this.menu,
  });

  final String status, elapsed, model, context, contextEnglish, completedTurn;
  final ScreenMenu? menu;
}

const _frameChars = '─━═│┃╭╮╰╯┌┐└┘├┤┬┴┼╌╍┄┅▔▁▏▕';
const _assistantMarkers = '●⏺•';
const _statusMarkers = '✻✶✳✢·⁚⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏';
const _menuCursor = '❯›>▶';
final _toolAction = RegExp(
  r'^(Read|Write|Edit|Bash|Shell|Glob|Grep|Search|WebFetch|WebSearch|Task|Todo|Update|Ran|Running|Explored|Edited|List)\b',
  caseSensitive: false,
);
final _listItem = RegExp(r'^(?:\d+[.)]|[-*•])\s');
final _menuOption = RegExp(r'^([❯›>▶]\s*)?(\d)[.)]\s+(.+)$');

/// Footer and status lines of Claude Code, Codex and Pi: shown as chips or
/// the working indicator, never as conversation.
final _footer = <RegExp>[
  RegExp(
    r'^⚠\uFE0F?\s*weekly limit:\s*\d+%\s+left\s*[·•]\s*/status$',
    caseSensitive: false,
  ),
  RegExp(r'^Local\s+ctrl\+x b cycle$', caseSensitive: false),
  RegExp(r'^[↑↓]\s?\d'), // Pi tokens: ↑167k ↓32k R4.5M …
  RegExp(r'^\([\w.\-]+\)\s+\S'), // Pi model: (openai-codex) gpt-5.6 • high
  RegExp(r'^[A-Za-z]:\\.*\([^()]+\)$'), // Pi cwd (branch)
  RegExp(r'^~?[/\\].*\([^()]+\)$'),
  RegExp(r'^\S+ (ON|OFF)\b'), // Pi extension flags: Jev OFF skills:…
  RegExp(r'^Elapsed \d', caseSensitive: false),
  RegExp(r'\d+% context left', caseSensitive: false),
  RegExp(r'esc to interrupt', caseSensitive: false),
  RegExp(r'^\? for shortcuts', caseSensitive: false),
  RegExp(r'auto mode on|accept edits on|plan mode on', caseSensitive: false),
  RegExp(r'^(ctrl|shift)\+', caseSensitive: false),
  RegExp(r'^(recap:|\(disable recaps)', caseSensitive: false),
];

/// Every row, with its indent, for what a CLI's command shows (CliPanel).
List<String> screenRows(Terminal terminal) {
  final lines = terminal.buffer.lines;
  return [
    for (var i = 0; i < lines.length; i++)
      _cells(lines[i], 0, lines[i].getTrimmedLength()),
  ];
}

String _lineText(BufferLine line) =>
    _cells(line, 0, line.getTrimmedLength()).trim();

/// The text of cells [from, to). ConPTY moves the cursor over blanks
/// instead of writing spaces, leaving empty cells that `getText` drops and
/// words that run together; those cells are spaces here. The second cell of
/// a wide character is skipped.
String _cells(BufferLine line, int from, int to) {
  final out = StringBuffer();
  for (var i = from; i < to; i++) {
    if (i > 0 && line.getWidth(i - 1) == 2) continue;
    final cp = line.getCodePoint(i);
    out.writeCharCode(cp == 0 ? 32 : cp);
  }
  return out.toString();
}

/// Block elements (▐▛███▜▌): logos and progress bars, never words.
final _blocks = RegExp('[▀-▟]+');

bool _isFrameRune(int rune) => _frameChars.contains(String.fromCharCode(rune));

/// `── ⁚ Working ─────` → `Working`; null for a line that is not a rule.
String? _ruleLabel(String value) {
  final frame = value.runes.where(_isFrameRune).length;
  if (frame < 6 || frame < value.runes.length * .6) return null;
  return value.replaceAll(RegExp('[$_frameChars$_statusMarkers]'), '').trim();
}

bool _isFooter(String value) => _footer.any((r) => r.hasMatch(value));

/// Claude Code's banner (`Opus 5.5 · Claude Max`) and the `/model` result.
final _claudeBanner = RegExp(
  r'^[^\w]*((?:Opus|Sonnet|Haiku|Fable) \d+(?:\.\d+)?(?: \([^)]*\))?)'
  r'(?: with (\w+) effort)?[^·]* · ',
);
final _claudeModelSet = RegExp(
  r'(?:Set model to|Kept model as) ((?:Opus|Sonnet|Haiku|Fable)[^()\n]*)',
);

/// Pi's footer ends with `(provider) model • effort`, alone on its line or
/// after the token counts; its banner says `Model: name`.
final _piModel = RegExp(
  r'(?:^|\s{2,})\([\w.\-]+\)\s+([^()]+?)\s*$|^Model: (?=\S+$)(\S+)$',
);

/// Codex's header box (`model: gpt-5.6 high  /model to change`) and its
/// footer (`gpt-5.6 high · 58% context left`).
final _codexModel = RegExp(
  r'^model:\s+(\S+(?: (?:minimal|low|medium|high|xhigh))?)'
  r'|^(\S+(?: (?:minimal|low|medium|high|xhigh))?)\s+·\s+\d+% context left',
);

final _codexCompleted = RegExp(
  '^[ $_frameChars•·▸▹▶‣]*'
  r'(Worked for \d+(?:\.\d+)?[hms](?:\s+\d+(?:\.\d+)?[hms])*\s*[•·]\s*\d{1,2}:\d{2})'
  '[ $_frameChars]*\$',
  caseSensitive: false,
);

ScreenInfo readScreenInfo(Terminal terminal) {
  final lines = terminal.buffer.lines;
  final from = max(0, lines.length - max<int>(terminal.viewHeight, 30));
  final visible = [
    for (var i = from; i < lines.length; i++) _lineText(lines[i]),
  ];
  final indents = [
    for (var i = from; i < lines.length; i++)
      _firstInk(lines[i], 0, lines[i].getTrimmedLength()),
  ];
  var status = '',
      elapsed = '',
      model = '',
      context = '',
      contextEnglish = '',
      effort = '';
  var completedTurn = '';
  for (final raw in visible) {
    final line = raw.replaceAll(RegExp(r'^[│┃]\s*|\s*[│┃]$'), '');
    if (line.isEmpty) continue;
    if (_codexCompleted.firstMatch(line) case final marker?) {
      completedTurn = marker[1]!;
      status = elapsed = '';
      continue;
    }
    final rule = _ruleLabel(line);
    if (rule != null) {
      // Claude Code writes its effort into the prompt box's border
      // (`── ◐ medium · /effort ──`); Pi its spinner (`── ⁚ Working ──`).
      if (_effortLabel.firstMatch(rule) case final m?) {
        effort = '${m[1]![0].toUpperCase()}${m[1]!.substring(1)}';
      } else if (rule.isNotEmpty &&
          (RegExp('[${_statusMarkers.replaceAll('·', '')}]').hasMatch(line) ||
              RegExp(r'(…|\.\.\.)$').hasMatch(rule))) {
        status = rule;
      }
      continue;
    }
    final pctOf = RegExp(r'(\d+(?:\.\d+)?)%/(\d+k)').firstMatch(line);
    if (pctOf != null) {
      context = 'konteks ${pctOf[1]}%';
      contextEnglish = 'context ${pctOf[1]}%';
    }
    final left = RegExp(r'(\d+)% context left').firstMatch(line);
    if (left != null) {
      context = 'sisa konteks ${left[1]}%';
      contextEnglish = '${left[1]}% context left';
    }
    for (final pattern in [_piModel, _codexModel]) {
      if (pattern.firstMatch(line) case final m?) {
        model = (m[1] ?? m[2]!).trim();
      }
    }
    if (_claudeBanner.firstMatch(line) case final m?) {
      final effort = m[2];
      model = effort == null
          ? m[1]!
          : '${m[1]} ${effort[0].toUpperCase()}${effort.substring(1)}';
    }
    if (_claudeModelSet.firstMatch(line) case final m?) model = m[1]!.trim();
    final e = RegExp(
      r'^Elapsed (\d+(?:\.\d+)?)s',
      caseSensitive: false,
    ).firstMatch(line);
    if (e != null) elapsed = _duration(double.parse(e[1]!));
    final first = String.fromCharCode(line.runes.first);
    if (_statusMarkers.contains(first) && line.length > 2) {
      final body = line.substring(first.length).trim();
      // "Crunched for 50s · done 20:27": the last turn's summary, not work.
      if (RegExp(r'^\S+ for \d|· done').hasMatch(body)) {
        status = elapsed = '';
        continue;
      }
      final paren = RegExp(r'^(.*?)\s*\((\d+[hms][^·•)]*)').firstMatch(body);
      // `·` also starts code and list lines: a status names its time or
      // trails off ("Thinking…").
      if (paren == null && !RegExp(r'(…|\.\.\.)$').hasMatch(body)) continue;
      status = (paren?[1] ?? body.split('(').first).trim();
      if (paren != null) elapsed = paren[2]!.trim();
    }
  }
  if (effort.isNotEmpty &&
      model.isNotEmpty &&
      !RegExp(
        r'\b(low|medium|high|xhigh|max)$',
        caseSensitive: false,
      ).hasMatch(model)) {
    model = '$model $effort';
  }
  return ScreenInfo(
    status: status,
    elapsed: elapsed,
    model: model,
    context: context,
    contextEnglish: contextEnglish,
    completedTurn: completedTurn,
    menu: _gateMenu(visible) ?? _menu(visible, indents),
  );
}

/// Pi's approval gate, answered with its own keys.
ScreenMenu? _gateMenu(List<String> visible) {
  final gate = piGate(visible);
  if (gate == null) return null;
  return ScreenMenu(
    gate.question,
    const ['Approve (y/Enter)', 'Reject (n/Esc)'],
    0,
    keys: const ['y', 'n'],
    command: _commandAbove(visible, gate.end),
  );
}

String _duration(double seconds) {
  final s = seconds.round();
  return s < 60 ? '${s}s' : '${s ~/ 60}m ${s % 60}s';
}

/// A line below a menu saying which key answers it. A permission names only
/// Esc; "esc to interrupt" is an agent at work.
final _menuHint = RegExp(
  r'\benter\b\s+(?:to\s+)?(?:select|confirm|continue|submit|save)\b'
  r'|\besc(?:ape)?\b[^·•]*\b(?:cancel|back|skip|exit)\b',
  caseSensitive: false,
);

/// The tabs over Claude Code's questions: `←  ☒ Tugas  ☐ Target  ✔ Submit  →`.
final _questionTabs = RegExp(r'^(?:←\s+)?[☐☒]\s+\S');

/// Where the answers to a multiple choice are sent; it has no number.
final _submitRow = RegExp(r'^([❯›>▶]\s*)?Submit$');
final _checkbox = RegExp(r'^\[([^\]])\]\s*');

String _unframed(String line) =>
    line.replaceAll(RegExp(r'^[│┃]\s*|\s*[│┃]$'), '').trim();

/// A numbered menu. Descriptions may stand between the options and a rule
/// before the last one (Claude Code's questions):
///
///     ❯ 1. Merah
///          Warna api
///       2. Type something.
///     ─────────────
///       3. Chat about this
///
/// Such gaps are only bridged above a hint that Enter selects, so numbered
/// prose is left alone. [indents]: where each line's text starts.
ScreenMenu? _menu(List<String> visible, List<int> indents) {
  final options = <String>[], details = <String>[];
  var selected = -1, start = -1, next = 0;
  var hinted = false, gaps = false, multiple = false;
  void add(String option, bool cursor) {
    options.insert(0, option);
    if (selected >= 0) selected++;
    if (cursor) selected = 0;
  }

  for (var i = visible.length - 1; i >= 0; i--) {
    final line = _unframed(visible[i]);
    final m = _menuOption.firstMatch(line);
    if (m == null) {
      if (options.isEmpty) continue;
      if (!hinted) break;
      final submit = _submitRow.firstMatch(line);
      if (submit != null &&
          i > 0 &&
          _checkbox.hasMatch(
            _menuOption.firstMatch(_unframed(visible[i - 1]))?[3] ?? '',
          )) {
        add('Submit', submit[1] != null);
      } else if (line.isNotEmpty && _ruleLabel(line) == null) {
        if (indents[i] < 4) break;
        details.insert(0, line);
      }
      gaps = true;
      continue;
    }
    final number = int.parse(m[2]!);
    if (options.isNotEmpty && number != next - 1) break;
    if (options.isEmpty) {
      hinted = visible.skip(i + 1).take(8).any(_menuHint.hasMatch);
    }
    var option = m[3]!.trim();
    if (_checkbox.firstMatch(option) case final box?) {
      multiple = true;
      option =
          '${box[1] == ' ' ? '☐' : '☑'} ${option.substring(box.end).trim()}';
    }
    if (details.isNotEmpty) {
      // A description that began beside the name goes on below it.
      final beside = option.contains(RegExp(r'\s{2,}'));
      final wrapped = RegExp(r'^(?:Yes|No),').hasMatch(option);
      option = '$option${beside || wrapped ? ' ' : ' · '}${details.join(' ')}';
      details.clear();
    }
    add(option, m[1] != null);
    next = number;
    start = i;
    if (number == 1) break;
  }
  if (options.length < 2 || selected < 0 || gaps && next != 1) {
    return _arrowMenu(visible, indents) ?? _keyMenu(visible);
  }
  var question = '';
  for (var i = start - 1; i >= max(0, start - 4); i--) {
    final line = _unframed(visible[i]);
    if (line.isNotEmpty && _ruleLabel(line) == null) {
      question = line;
      break;
    }
  }
  for (var i = start - 1; i >= max(0, start - 24); i--) {
    final line = _unframed(visible[i]);
    if (_ruleLabel(line) != null) break;
    if (!_questionTabs.hasMatch(line)) continue;
    // All of it: a long question wraps, and the last tab lists the answers.
    final text = StringBuffer();
    for (final part in visible.sublist(i + 1, start).map(_unframed)) {
      if (part.isEmpty) continue;
      if (text.isNotEmpty) {
        text.write(RegExp(r'^[●→]').hasMatch(part) ? '\n' : ' ');
      }
      text.write(part);
    }
    if (text.isNotEmpty) question = '$text';
    break;
  }
  // A picker's title stands over what it says about the choice.
  final (title, _) = _dialogText(visible, start);
  if (title != question && _pickerTitle.hasMatch(title)) {
    question = question.isEmpty ? title : '$title\n$question';
  }
  final (tool, shown, reason) = _toolBlock(visible, start);
  var effort = '';
  for (
    var i = start;
    i < min(visible.length, start + options.length + 6);
    i++
  ) {
    final m = _effort.firstMatch(visible[i]);
    if (m != null) effort = '${m[1]![0].toUpperCase()}${m[1]!.substring(1)}';
  }
  return ScreenMenu(
    question,
    options,
    selected,
    command: shown.isNotEmpty ? shown : _commandAbove(visible, start),
    reason: reason,
    tool: tool,
    effort: effort,
    // `Submit` stands between the numbers.
    numbered: !multiple,
    multiple: multiple,
  );
}

/// An unnumbered list with a `→` cursor, such as Pi's model picker:
///
///     → ✓ mai-code-1.1-flash [github-copilot]
///       gpt-5.6-sol [openai-codex] · default
///     (1/66)
///     Enter to select · Ctrl+S to set as default
///
/// or with `❯`, as Claude Code asks whether a folder is trusted.
///
/// Only taken as a menu when a hint to press Enter follows it, so prose with
/// an arrow is left alone. Answered like a numbered menu: arrows, then Enter.
ScreenMenu? _arrowMenu(List<String> visible, List<int> indents) {
  final cursor = visible.lastIndexWhere(
    (l) => RegExp(r'^[→❯] ').hasMatch(l) && !_menuOption.hasMatch(l),
  );
  if (cursor < 0) return null;
  bool ends(String line) =>
      line.isEmpty ||
      _ruleLabel(line) != null ||
      RegExp(r'^\(\d+/\d+\)$').hasMatch(line) ||
      line.startsWith('> ') ||
      line == '>';
  var first = cursor, last = cursor;
  while (first > 0 && !ends(visible[first - 1])) {
    first--;
  }
  while (last < visible.length - 1 && !ends(visible[last + 1])) {
    last++;
  }
  final hint = visible.skip(last + 1).take(8).any(_menuHint.hasMatch);
  if (!hint) return null;
  final rows = <String>[];
  var selected = 0;
  for (var i = first; i <= last; i++) {
    // Options stand right of the cursor; a long one wraps back under it.
    if (i != cursor && indents[i] <= indents[cursor]) {
      if (rows.isEmpty) return null;
      rows.last = '${rows.last} ${visible[i]}';
      continue;
    }
    if (i == cursor) selected = rows.length;
    rows.add(visible[i].replaceFirst(RegExp(r'^[→❯]\s*'), ''));
  }
  if (rows.length < 2) return null;
  final options = [
    for (final row in rows)
      // A provider in brackets shows as the option's badge.
      row.replaceAllMapped(RegExp(r'\s*\[([^\]]+)\]'), (m) => ' (${m[1]})'),
  ];
  final models = rows.every((l) => RegExp(r'\[[^\]]+\]').hasMatch(l));
  // The filter line above the list and the count below it.
  String? search;
  for (var i = first - 1; i >= max(0, first - 3); i--) {
    final m = RegExp(r'^>\s?(.*)$').firstMatch(visible[i].trim());
    if (m != null) {
      search = m[1]!.trim();
      break;
    }
  }
  var total = options.length;
  if (last + 1 < visible.length) {
    final m = RegExp(r'^\(\d+/(\d+)\)$').firstMatch(visible[last + 1].trim());
    if (m != null) total = int.parse(m[1]!);
  }
  final (question, reason) = models || search != null
      ? (models ? 'Select model' : '', '')
      : _dialogText(visible, first);
  return ScreenMenu(
    question,
    options,
    selected,
    reason: reason,
    numbered: false,
    search: search,
    total: total,
  );
}

final _pickerTitle = RegExp(
  r'^(?:select|choose|switch)\b.*\bmodel',
  caseSensitive: false,
);

/// What a dialog says between the rule over it and its options at [from]:
/// its title (with the folder a trust prompt names), then the rest.
(String, String) _dialogText(List<String> visible, int from) {
  final top = visible.lastIndexWhere(
    (l) => l.isNotEmpty && _ruleLabel(l) != null,
    max(0, from - 1),
  );
  if (top < 0 || from - top > 24) return ('', '');
  final lines = [
    for (final line in visible.sublist(top + 1, from).map(_unframed))
      if (line.isNotEmpty && line != 'Security guide') line,
  ];
  if (lines.isEmpty) return ('', '');
  final title = lines.first.endsWith(':') && lines.length > 1 ? 2 : 1;
  return (lines.take(title).join(' '), lines.skip(title).join(' '));
}

/// `◐ medium · /effort` on Claude Code's prompt border.
final _effortLabel = RegExp(
  r'\b(low|medium|high|xhigh|max)\b.*/effort',
  caseSensitive: false,
);

final _effort = RegExp(
  r'\b(low|medium|high|xhigh|max)\s+effort\b',
  caseSensitive: false,
);

/// Claude Code's permission block above its question: a title line
/// (`Bash command`), the command, then the reason it gives.
final _toolTitle = RegExp(
  r'^(Bash|Shell|PowerShell|Edit|Write|Create|Read|Fetch|WebFetch|WebSearch|MCP|Notebook)\b[\w ]{0,20}$',
);

/// Claude Code's lines around what a permission is about.
final _dashes = RegExp(r'^╌{8,}$');

/// The block with dashed lines around the whole command, or the file's text:
/// (tool, command or file, the rest). Null without them.
(String, String, String)? _dashedBlock(List<String> visible, int from) {
  final rows = [for (final l in visible.take(from)) _unframed(l)];
  final last = rows.lastIndexWhere(_dashes.hasMatch);
  if (last < 0 || from - last > 6) return null;
  var top = last - 1, first = -1;
  while (top >= 0 &&
      (_dashes.hasMatch(rows[top]) || _ruleLabel(rows[top]) == null)) {
    if (_dashes.hasMatch(rows[top])) first = top;
    top--;
  }
  final head = [
    for (final l in rows.sublist(top + 1, max(first, top + 1)))
      if (l.isNotEmpty && !l.startsWith('Tip: ')) l,
  ];
  final inside = rows
      .sublist(first < 0 ? top + 1 : first + 1, last)
      .where((l) => l.isNotEmpty)
      .join('\n');
  final tool = head.isEmpty ? '' : _toolTitle.firstMatch(head.first)?[1] ?? '';
  // Around a command the lines hold the command; else a file's text.
  if (head.length > 1 &&
      !RegExp(r'^(?:Bash|Shell|PowerShell)$').hasMatch(tool)) {
    return (tool, head[1], [...head.skip(2), inside].join('\n'));
  }
  return (tool, inside, head.skip(1).join('\n'));
}

(String, String, String) _toolBlock(List<String> visible, int from) {
  if (_dashedBlock(visible, from) case final block?) return block;
  for (var i = from - 1; i >= max(0, from - 14); i--) {
    final line = visible[i].replaceAll(RegExp(r'^[│┃]\s*|\s*[│┃]$'), '').trim();
    final m = _toolTitle.firstMatch(line);
    if (m == null) continue;
    final rest = [
      for (var j = i + 1; j < from; j++)
        visible[j].replaceAll(RegExp(r'^[│┃]\s*|\s*[│┃]$'), '').trim(),
    ].where((l) => l.isNotEmpty && _ruleLabel(l) == null).toList();
    if (rest.isEmpty) return ('', '', '');
    // The last line before the menu is its question, not the reason.
    final reason = rest.length > 2 ? rest[1] : '';
    return (m[1]!, rest.first, reason);
  }
  return ('', '', '');
}

/// `$ cargo test` or Pi's `"command": "cargo test"` above line [from].
final _shownCommand = RegExp(r'^(?:\$ (.+)|"command":\s*"(.*)",?)$');

String _commandAbove(List<String> visible, int from) {
  for (var i = from - 1; i >= max(0, from - 26); i--) {
    final line = visible[i].replaceAll(RegExp(r'^[│┃]\s*|\s*[│┃]$'), '').trim();
    final m = _shownCommand.firstMatch(line);
    if (m == null) continue;
    return m[1] ?? m[2]!.replaceAll(r'\"', '"').replaceAll(r'\\', r'\');
  }
  return '';
}

/// One hint of a key prompt: `y/Enter approve`, `n/Esc reject`.
final _keyHint = RegExp(
  r'^(\S+)\s+(approve|reject|allow|deny|accept|decline|confirm|cancel)$',
  caseSensitive: false,
);

/// A prompt answered by keys, read off its help line near the bottom; the
/// question is the topmost line asking something above it.
ScreenMenu? _keyMenu(List<String> visible) {
  var inked = 0;
  for (var i = visible.length - 1; i >= 0 && inked < 8; i--) {
    if (visible[i].trim().isEmpty) continue;
    inked++;
    final options = <String>[], keys = <String>[];
    for (final part in visible[i].split('•')) {
      final m = _keyHint.firstMatch(part.trim());
      final key = m == null ? null : _keyToType(m[1]!);
      if (key == null) continue;
      final action = m![2]!;
      options.add('${action[0].toUpperCase()}${action.substring(1)} (${m[1]})');
      keys.add(key);
    }
    if (options.length < 2) continue;
    var question = '';
    for (var j = i - 1; j >= max(0, i - 26); j--) {
      final line = visible[j].trim();
      if (line.endsWith('?')) question = line;
    }
    return ScreenMenu(
      question,
      options,
      0,
      keys: keys,
      command: _commandAbove(visible, i),
    );
  }
  return null;
}

/// `y/Enter` → `y`: the first key of a hint that can be typed.
String? _keyToType(String hint) {
  for (final key in hint.split('/')) {
    switch (key.toLowerCase()) {
      case 'enter' || 'return':
        return '\r';
      case 'esc' || 'escape':
        return '\x1b';
      case _ when key.length == 1:
        return key;
    }
  }
  return null;
}

/// The conversation as the TUI shows it, for CLIs without a readable
/// transcript. Chrome, footers and status lines are left out.
List<ChatItem> readScreen(Terminal terminal) {
  final lines = terminal.buffer.lines;
  final start = max(0, lines.length - 2000);
  final result = <ChatItem>[];
  var separated = true;
  var previousIndent = -1, userIndent = -1;
  // Where the words of a bulleted line start: its wrapped lines hang there.
  var hangIndent = -1;
  var lastMonospace = false;
  // Lines left of the banner after "Claude Code v…": model and folder.
  var banner = 0;
  final stop = _dialogTop(terminal) ?? _inputBoxTop(terminal, start);

  for (var i = start; i < stop; i++) {
    final line = lines[i];
    var end = line.getTrimmedLength();
    if (end == 0) {
      separated = true;
      continue;
    }
    var from = _firstInk(line, 0, end);
    if (from >= end) {
      separated = true;
      continue;
    }
    if (_isSideFrame(line.getCodePoint(from))) {
      if (_isSideFrame(line.getCodePoint(end - 1))) end--;
      from = _firstInk(line, from + 1, end);
      if (from >= end) continue;
    }

    final raw = stripTerminalReplies(
      _cells(line, from, end).replaceAll(_blocks, ' '),
    ).trim();
    if (_codexCompleted.hasMatch(raw)) {
      userIndent = -1;
      separated = true;
      continue;
    }
    if (raw.isEmpty || _ruleLabel(raw) != null || _onlyFrame(raw)) {
      separated = true;
      continue;
    }
    if (_isFooter(raw) ||
        RegExp(r'^›\s*_?\s*OpenAI Codex \(v[\d.]+\)').hasMatch(raw) ||
        _menuOption.hasMatch(raw) && raw.startsWith(RegExp('[$_menuCursor]'))) {
      continue;
    }

    final first = String.fromCharCode(raw.runes.first);
    var text = raw;
    var kind = ChatKind.agent;
    var monospace = _looksLikeCode(raw);

    final marker = '>›❯$_assistantMarkers$_statusMarkers⎿└'.contains(first);
    if (userIndent >= 0 && !marker && from > userIndent) {
      // The owner's message went on over more lines, indented under ❯.
      if (result.isNotEmpty && result.last.kind == ChatKind.user) {
        result.last.text = _append(result.last.text, raw, newline: separated);
        separated = false;
        continue;
      }
    }
    userIndent = -1;

    if ((first == '>' || first == '›' || first == '❯') && from <= 3) {
      text = raw.substring(first.length).trimLeft();
      if (_isPromptNoise(text)) continue;
      kind = ChatKind.user;
      userIndent = from;
    } else if (_statusMarkers.contains(first) || _looksLikeStatus(raw)) {
      continue;
    } else if (_assistantMarkers.contains(first)) {
      text = raw.substring(first.length).trimLeft();
      if (_toolAction.hasMatch(text)) kind = ChatKind.tool;
    } else if (first == '⎿' || first == '└') {
      text = raw.substring(first.length).trimLeft();
      if (result.isNotEmpty && result.last.kind == ChatKind.tool) {
        result.last.result = _append(result.last.result, text, newline: true);
        separated = false;
        previousIndent = from;
        continue;
      }
      kind = ChatKind.tool;
    } else if (_toolAction.hasMatch(raw) && from <= 3) {
      kind = ChatKind.tool;
    }

    text = text.trim();
    if (banner > 0) {
      banner--;
      continue;
    }
    if (text.toLowerCase().startsWith('claude code v')) banner = 2;
    if (text.isEmpty || _isChrome(text)) continue;

    if (kind == ChatKind.agent &&
        result.isNotEmpty &&
        result.last.kind == ChatKind.tool &&
        from > previousIndent) {
      result.last.result = _append(result.last.result, text, newline: true);
      separated = false;
      previousIndent = from;
      continue;
    }

    final canJoin =
        !separated &&
        result.isNotEmpty &&
        result.last.kind == kind &&
        kind != ChatKind.tool &&
        from == previousIndent;
    final hanging =
        !separated &&
        result.isNotEmpty &&
        result.last.kind == kind &&
        kind == ChatKind.agent &&
        from == hangIndent &&
        !_listItem.hasMatch(text) &&
        !monospace;
    if (hanging) {
      // Codex wraps a `•` paragraph or list item under its first word.
      result.last.text = _append(result.last.text, text);
      separated = false;
      continue;
    }
    if (canJoin) {
      // Wrapped prose joins with a space; lists and code keep their lines.
      final keepLine = monospace || lastMonospace || _listItem.hasMatch(text);
      result.last.text = _append(result.last.text, text, newline: keepLine);
    } else {
      result.add(
        ChatItem(kind, text, name: kind == ChatKind.tool ? 'screen' : ''),
      );
    }
    lastMonospace = monospace;
    separated = false;
    previousIndent = from;
    final bullet = _listItem.firstMatch(text);
    hangIndent = raw != text
        ? from + raw.length - text.length
        : bullet != null
        ? from + bullet.end
        : -1;
  }
  return result;
}

/// Screen paragraphs that repeat a message sent from this phone are the
/// owner's, even when the CLI (Pi) draws no prompt marker before them.
List<ChatItem> markSent(List<ChatItem> items, Iterable<String> sent) {
  final keys = {for (final message in sent) _squash(message)};
  if (keys.isEmpty) return items;
  return [
    for (final item in items)
      item.kind == ChatKind.agent && keys.contains(_squash(item.text))
          ? ChatItem(ChatKind.user, item.text)
          : item,
  ];
}

String _squash(String value) =>
    stripTerminalReplies(value).replaceAll(RegExp(r'\s+'), ' ').trim();

/// The rule over an open dialog with unnumbered options (a trust prompt): the
/// menu card shows it, and its `❯` is no message of the owner's.
int? _dialogTop(Terminal terminal) {
  final lines = terminal.buffer.lines;
  final from = max(0, lines.length - max<int>(terminal.viewHeight, 30));
  final visible = [
    for (var i = from; i < lines.length; i++) _lineText(lines[i]),
  ];
  final indents = [
    for (var i = from; i < lines.length; i++)
      _firstInk(lines[i], 0, lines[i].getTrimmedLength()),
  ];
  if (_arrowMenu(visible, indents) == null) return null;
  final cursor = visible.lastIndexWhere((l) => RegExp(r'^[→❯] ').hasMatch(l));
  final top = visible.lastIndexWhere(
    (l) => l.isNotEmpty && _ruleLabel(l) != null,
    cursor,
  );
  return top < 0 ? null : from + top;
}

/// Where the CLI's input box starts: the second-to-last rule near the
/// bottom (Claude Code and Pi draw the box between two rules). What is
/// typed there is not sent yet, and the footer below it is chrome.
int _inputBoxTop(Terminal terminal, int start) {
  final lines = terminal.buffer.lines;
  final rules = <int>[];
  for (var i = lines.length - 1; i >= max(start, lines.length - 40); i--) {
    final text = _lineText(lines[i]);
    if (text.isNotEmpty && _ruleLabel(text) != null) {
      rules.add(i);
      if (rules.length == 2) break;
    }
  }
  if (rules.length == 2 && rules[0] - rules[1] <= 14) return rules[1];
  return lines.length;
}

int _firstInk(BufferLine line, int from, int to) {
  while (from < to) {
    final cp = line.getCodePoint(from);
    if (cp != 0 && cp != 32) break;
    from++;
  }
  return from;
}

bool _isSideFrame(int codePoint) => codePoint == 0x2502 || codePoint == 0x2503;

bool _onlyFrame(String value) =>
    value.runes.every((rune) => rune == 32 || _isFrameRune(rune));

bool _looksLikeCode(String value) =>
    RegExp(r'^[$>]\s|^[A-Za-z]:\\|^[/~].*/|^\{.*\}$').hasMatch(value) ||
    RegExp(r'\S {3,}\S').hasMatch(value) ||
    RegExp(r'^\|.*\|$').hasMatch(value);

bool _looksLikeStatus(String value) {
  final lower = value.toLowerCase();
  return lower.contains('clauding') ||
      RegExp(r'^(sautéed|worked|cooked|churned|brewed) for').hasMatch(lower) ||
      lower.startsWith('thinking…') ||
      lower.startsWith('thinking...') ||
      lower.startsWith('working');
}

bool _isPromptNoise(String value) {
  final lower = value.toLowerCase();
  return value.isEmpty ||
      lower.startsWith('ask claude') ||
      lower.startsWith('ask codex') ||
      lower.startsWith('try "') ||
      lower.startsWith('implement {feature}') ||
      lower == 'type a message';
}

bool _isChrome(String value) {
  final lower = value.toLowerCase();
  return lower.startsWith('claude code v') ||
      lower.startsWith('openai codex (v') ||
      lower.startsWith('pi v') ||
      lower == 'remote control';
}

String _append(String current, String next, {bool newline = false}) {
  if (current.isEmpty) return next;
  return '$current${newline ? '\n' : ' '}$next';
}
