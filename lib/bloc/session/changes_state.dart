import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/changed_file.dart';

part 'changes_state.freezed.dart';

/// The session folder's changed files, and the diffs opened so far.
@Freezed(equal: false, makeCollectionsUnmodifiable: false)
abstract class ChangesState with _$ChangesState {
  const factory ChangesState({
    @Default(true) bool loading,
    Object? error,
    @Default(<ChangedFile>[]) List<ChangedFile> files,
    @Default(<String, FileDiff>{}) Map<String, FileDiff> diffs,

    /// Paths whose diff is shown.
    @Default(<String>{}) Set<String> open,
  }) = _ChangesState;

  const ChangesState._();

  /// Lines added and removed over all files, once every diff is known.
  (int, int)? get counts {
    if (files.isEmpty) return null;
    var added = 0, removed = 0;
    for (final file in files) {
      final diff = diffs[file.path];
      if (diff == null || !diff.complete) return null;
      added += diff.added;
      removed += diff.removed;
    }
    return (added, removed);
  }
}
