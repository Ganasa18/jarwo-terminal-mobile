import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:jarwo_terminal_mobile/domain/models/github/github.dart';

part 'pull_state.freezed.dart';

@Freezed(equal: false)
abstract class PullState with _$PullState {
  const factory PullState({
    /// Null until it was read once.
    PullRequest? pull,
    Object? error,

    /// Null until its files were asked for.
    List<PatchFile>? files,
    Object? filesError,

    /// Not sent yet: they go with the review.
    @Default(<LineDraft>[]) List<LineDraft> drafts,

    /// Something is on its way to GitHub.
    @Default(false) bool sending,
  }) = _PullState;
}
