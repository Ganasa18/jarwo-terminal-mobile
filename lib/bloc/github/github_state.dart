import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:jarwo_terminal_mobile/domain/models/github/github.dart';

part 'github_state.freezed.dart';

/// The lists of the GitHub tab.
enum GithubList {
  pulls('pr', 'open'),
  merged('pr', 'closed'),
  issues('issue', 'open'),
  closed('issue', 'closed');

  const GithubList(this.kind, this.state);
  final String kind, state;
}

@Freezed(equal: false)
abstract class GithubState with _$GithubState {
  const factory GithubState({
    /// The project it is about; empty while no PC is connected.
    @Default('') String root,
    @Default(false) bool online,

    /// The PC can read GitHub.
    @Default(false) bool supported,
    @Default(GithubCounts()) GithubCounts counts,
    @Default(<GithubList, List<GithubRow>>{})
    Map<GithubList, List<GithubRow>> rows,
    @Default(<GithubList>{}) Set<GithubList> loading,

    /// Why the last question failed.
    Object? error,
  }) = _GithubState;

  const GithubState._();

  /// The number on the tab.
  int get needsYou =>
      rows[GithubList.pulls]?.where((r) => r.needsYou).length ?? 0;
}
