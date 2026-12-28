import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart';

/// One file the working tree changed, as Git names it.
class ChangedFile {
  const ChangedFile(this.path, this.status, {this.oldPath = ''});

  /// The rows of the PC's `files` answer; older PCs send pairs.
  static List<ChangedFile> list(Object? rows) => [
    for (final row in rows as List? ?? const [])
      if (row is Json && row['path'] is String)
        ChangedFile(
          text(row, 'path'),
          text(row, 'status'),
          oldPath: text(row, 'old_path'),
        )
      else if (row is List && row.length >= 2)
        ChangedFile('${row[0]}', '${row[1]}'),
  ];

  final String path, status, oldPath;
}

/// A changed file's diff, once it is asked for.
class FileDiff {
  const FileDiff({
    this.loading = false,
    this.binary = false,
    this.truncated = false,
    this.error,
    this.hunks = const [],
  });

  final bool loading, binary, truncated;
  final Object? error;
  final List<DiffHunk> hunks;

  /// Whether every line is here, so its counts are true.
  bool get complete => !loading && error == null && !truncated;
  int get added => hunks.fold(0, (sum, h) => sum + h.added);
  int get removed => hunks.fold(0, (sum, h) => sum + h.removed);
}
