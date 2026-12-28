import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart';

/// Whether the owner decided on a file an agent changed.
enum EditDecision { waiting, kept, reverted }

enum EditAction { keep, revert, undo }

/// A file an agent changed. The edit is on the PC's disk already; the owner
/// accepts it or puts it back (PC contract: docs/mobile/agent-edits.md).
class AgentEdit {
  const AgentEdit({
    required this.path,
    this.state = 'edit',
    this.added = 0,
    this.removed = 0,
    this.stamp = '',
    this.decision = EditDecision.waiting,
    this.canRevert = false,
    this.changed = false,
    this.outside = false,
    this.touched = false,
    this.running = false,
  });

  factory AgentEdit.of(Json row) => AgentEdit(
    path: text(row, 'path'),
    state: text(row, 'state'),
    added: number(row, 'add'),
    removed: number(row, 'del'),
    stamp: text(row, 'stamp'),
    decision: switch (row['did']) {
      'kept' => EditDecision.kept,
      'reverted' => EditDecision.reverted,
      _ => EditDecision.waiting,
    },
    canRevert: row['can_revert'] == true,
    changed: row['changed'] == true,
    outside: row['outside'] == true,
    touched: row['touched'] == true,
    running: row['running'] == true,
  );

  final String path;

  /// `new`, `edit` or `gone`.
  final String state;
  final int added, removed;

  /// Names the change as it is now; a decision goes with it.
  final String stamp;
  final EditDecision decision;
  final bool canRevert;

  /// The file is not as the agent left it.
  final bool changed;

  /// Outside the session's folder.
  final bool outside;

  /// A part of it was decided: that can be undone.
  final bool touched;

  /// Made by the turn that still runs: to read only.
  final bool running;

  bool get waiting => decision == EditDecision.waiting && !running;
  String get key => running ? '~$path' : path;

  /// Another mark means another patch.
  String get mark => '$stamp:$added:$removed:$changed:${decision.name}';
}

/// A changed file's patch, once it is asked for.
class EditDiff {
  const EditDiff({
    this.mark = '',
    this.loading = false,
    this.error,
    this.hunks = const [],
    this.newer = const [],
    this.stamp = '',
    this.parts = false,
    this.hidden = false,
    this.truncated = false,
  });

  factory EditDiff.of(Json data, String mark) => EditDiff(
    mark: mark,
    hunks: parseHunks(text(data, 'patch')),
    newer: parseHunks(text(data, 'newer')),
    stamp: text(data, 'stamp'),
    parts: data['parts'] == true,
    hidden: data['hidden'] == true,
    truncated: data['truncated'] == true,
  );

  /// The [AgentEdit.mark] it was asked for.
  final String mark;
  final bool loading;
  final Object? error;
  final List<DiffHunk> hunks;

  /// What changed since the agent left the file.
  final List<DiffHunk> newer;
  final String stamp;

  /// Its parts can be decided one by one.
  final bool parts;

  /// It may hold secrets: only its name shows.
  final bool hidden;
  final bool truncated;
}

/// How the files of one turn stand, for the line under an answer.
class TurnStand {
  const TurnStand(this.waiting, this.kept, this.reverted);
  final int waiting, kept, reverted;
}
