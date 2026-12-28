import 'dart:async';

import 'package:jarwo_terminal_mobile/bloc/github/github_state.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_state.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/safe_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/github/github.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/pc/pc_client.dart';

const githubCapability = 'github_v1';
const _patience = Duration(minutes: 1);

/// The pull requests and issues of the chosen project. The PC asks GitHub
/// with the account signed in there.
class GithubCubit extends SafeCubit<GithubState> {
  GithubCubit(this._pc, this._pipeline) : super(const GithubState()) {
    _watch = _pipeline.stream.listen(_follow);
    _follow(_pipeline.state);
  }

  final PcClient _pc;
  final PipelineCubit _pipeline;
  late final StreamSubscription<PipelineState> _watch;
  final _asked = <GithubList, DateTime>{};

  /// Comments on lines that wait for their review, by pull request. They
  /// outlive its page, not the app.
  final _drafts = <(String, int), List<LineDraft>>{};

  void _follow(PipelineState p) {
    final supported = p.capabilities.contains(githubCapability);
    final moved = p.root != state.root;
    if (!moved && p.online == state.online && supported == state.supported) {
      return;
    }
    final back = p.online && supported && !(state.online && state.supported);
    if (moved) _asked.clear();
    emit(
      moved
          ? GithubState(root: p.root, online: p.online, supported: supported)
          : state.copyWith(online: p.online, supported: supported),
    );
    if (moved || back) unawaited(load(GithubList.pulls));
  }

  /// [lists] once more, unless they were read less than a minute ago.
  void refreshOld(List<GithubList> lists) {
    final old = DateTime.now().subtract(const Duration(minutes: 1));
    for (final list in lists) {
      if (_asked[list]?.isAfter(old) ?? false) continue;
      unawaited(load(list));
    }
  }

  Future<void> load(GithubList list) async {
    final root = state.root;
    if (!state.online || !state.supported || root.isEmpty) return;
    if (state.loading.contains(list)) return;
    _asked[list] = DateTime.now();
    emit(state.copyWith(loading: {...state.loading, list}));
    try {
      final reply = await _pc.request('github_list', {
        'root': root,
        'kind': list.kind,
        'state': list.state,
      }, _patience);
      if (root != state.root) return;
      emit(
        state.copyWith(
          counts: GithubCounts.fromJson(
            reply['counts'] is Json ? reply['counts'] as Json : const {},
          ),
          rows: {...state.rows, list: _rows(reply)},
          loading: {...state.loading}..remove(list),
          error: null,
        ),
      );
    } on Object catch (error) {
      if (root != state.root) return;
      _asked.remove(list);
      emit(
        state.copyWith(loading: {...state.loading}..remove(list), error: error),
      );
    }
  }

  /// Open and closed ones with these words.
  Future<List<GithubRow>> search(String words, {required bool issues}) async =>
      _rows(
        await _pc.request('github_list', {
          'root': state.root,
          'kind': issues ? 'issue' : 'pr',
          'query': words,
        }, _patience),
      );

  /// Its number.
  Future<int> newIssue(String title, String body) async {
    final reply = await _pc.request('github_issue_new', {
      'root': state.root,
      'title': title,
      'text': body,
    }, _patience);
    unawaited(load(GithubList.issues));
    return number(reply, 'number');
  }

  List<LineDraft> drafts(String root, int number) =>
      _drafts[(root, number)] ?? const [];

  void keepDrafts(String root, int number, List<LineDraft> drafts) =>
      drafts.isEmpty
      ? _drafts.remove((root, number))
      : _drafts[(root, number)] = drafts;

  static List<GithubRow> _rows(Json reply) =>
      objects(reply['items']).map(GithubRow.fromJson).toList();

  @override
  Future<void> close() async {
    await _watch.cancel();
    return super.close();
  }
}
