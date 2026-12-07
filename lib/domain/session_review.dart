import 'dart:convert';

import 'chat.dart';
import 'models.dart';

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
