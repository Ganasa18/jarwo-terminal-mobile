import 'dart:convert';

import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_models.dart';

enum TaskStatus { pending, running, completed }

class SessionTask {
  const SessionTask(this.title, this.status);
  final String title;
  final TaskStatus status;
  bool get done => status == TaskStatus.completed;
}

/// The most recent complete, valid task snapshot from an actual tool call.
List<SessionTask> sessionTasks(List<ChatItem> items) {
  var latest = <SessionTask>[];
  for (final item in items) {
    final name = item.name.toLowerCase().split('.').last;
    if (item.kind != ChatKind.tool ||
        !const ['todowrite', 'update_plan', 'todo'].contains(name))
      continue;
    try {
      final args = jsonDecode(item.text);
      if (args is! Json) continue;
      final raw = args[name == 'update_plan' ? 'plan' : 'todos'];
      if (raw is! List) continue;
      final tasks = <SessionTask>[];
      var valid = true;
      for (final row in raw) {
        if (row is! Json) {
          valid = false;
          break;
        }
        final title = text(
          row,
          name == 'update_plan' ? 'step' : 'content',
        ).trim();
        final status = switch (row['status']) {
          'pending' => TaskStatus.pending,
          'in_progress' => TaskStatus.running,
          'completed' => TaskStatus.completed,
          _ => null,
        };
        if (title.isEmpty || status == null) {
          valid = false;
          break;
        }
        tasks.add(SessionTask(title, status));
      }
      if (valid) latest = tasks;
    } on FormatException {
      /* A truncated tool input is not a new plan. */
    }
  }
  return latest;
}

String reviewDraft(String draft, {String? path, bool proceed = false}) {
  final context = proceed
      ? 'Oke, lanjutkan pekerjaan pada sesi ini.'
      : 'Tolong revisi file "$path": ';
  return draft.trim().isEmpty ? context : '$draft\n\n$context';
}

class DiffLine {
  const DiffLine(this.text, this.mark);
  final String text, mark;
}

List<DiffLine> diffLines(String patch) {
  final lines = patch.split('\n');
  if (lines.isNotEmpty && lines.last.isEmpty) lines.removeLast();
  var hunk = false;
  return [
    for (final line in lines)
      (() {
        if (line.startsWith('diff --git ')) hunk = false;
        if (line.startsWith('@@')) {
          hunk = true;
          return DiffLine(line, ' ');
        }
        if (hunk &&
            line.isNotEmpty &&
            const ['+', '-', ' '].contains(line[0])) {
          return DiffLine(line.substring(1), line[0]);
        }
        return DiffLine(line, ' ');
      })(),
  ];
}

/// One line of a unified diff hunk, with its numbers in the old and new
/// file (0 where the line does not exist on that side).
class HunkLine {
  const HunkLine(this.mark, this.text, this.oldNo, this.newNo);
  final String mark, text;
  final int oldNo, newNo;
}

class DiffHunk {
  const DiffHunk(this.header, this.lines);
  final String header;
  final List<HunkLine> lines;
  int get added => lines.where((l) => l.mark == '+').length;
  int get removed => lines.where((l) => l.mark == '-').length;
}

final _hunkHeader = RegExp(r'^@@ -(\d+)(?:,\d+)? \+(\d+)(?:,\d+)? @@');

/// The hunks of a unified diff; file headers and anything outside a hunk
/// are left out.
List<DiffHunk> parseHunks(String patch) {
  final hunks = <DiffHunk>[];
  String? header;
  var lines = <HunkLine>[];
  var oldNo = 0, newNo = 0;
  void close() {
    if (header != null) hunks.add(DiffHunk(header!, lines));
    header = null;
    lines = [];
  }

  for (final raw in patch.split('\n')) {
    final line = raw.endsWith('\r') ? raw.substring(0, raw.length - 1) : raw;
    final match = _hunkHeader.firstMatch(line);
    if (match != null) {
      close();
      header = line;
      oldNo = int.parse(match[1]!);
      newNo = int.parse(match[2]!);
      continue;
    }
    if (line.startsWith('diff --git ')) {
      close();
      continue;
    }
    if (header == null || line.isEmpty) continue;
    switch (line[0]) {
      case '+':
        lines.add(HunkLine('+', line.substring(1), 0, newNo++));
      case '-':
        lines.add(HunkLine('-', line.substring(1), oldNo++, 0));
      case ' ':
        lines.add(HunkLine(' ', line.substring(1), oldNo++, newNo++));
      default:
        // "\ No newline at end of file" and similar notes.
        lines.add(HunkLine(r'\', line, 0, 0));
    }
  }
  close();
  return hunks;
}
