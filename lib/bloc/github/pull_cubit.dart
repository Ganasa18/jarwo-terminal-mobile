import 'dart:async';

import 'package:jarwo_terminal_mobile/bloc/github/github_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/github/github_state.dart';
import 'package:jarwo_terminal_mobile/bloc/github/pull_state.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/safe_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/github/github.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/pc/pc_client.dart';

const _patience = Duration(minutes: 1);

/// One pull request: read it, comment, review and merge. Nothing is sent
/// twice by itself; after a failure it is read again, so what did arrive
/// shows.
class PullCubit extends SafeCubit<PullState> {
  PullCubit(this._pc, this._github, this.number)
    : root = _github.state.root,
      super(PullState(drafts: _github.drafts(_github.state.root, number))) {
    unawaited(load());
  }

  final PcClient _pc;
  final GithubCubit _github;
  final String root;
  final int number;

  Future<Json> _ask(String type, [Json more = const {}]) =>
      _pc.request(type, {'root': root, 'number': number, ...more}, _patience);

  Future<void> load() async {
    try {
      final reply = await _ask('github_pr');
      final pull = PullRequest.fromJson(
        reply['pr'] is Json ? reply['pr'] as Json : const {},
      );
      final pushed = state.pull != null && state.pull!.sha != pull.sha;
      emit(state.copyWith(pull: pull, error: null));
      if (pushed && state.files != null) await loadFiles();
    } on Object catch (error) {
      emit(state.copyWith(error: error));
    }
  }

  Future<void> loadFiles() async {
    try {
      final files = patchFiles(await _ask('github_files'));
      emit(state.copyWith(files: files, filesError: null));
    } on Object catch (error) {
      emit(state.copyWith(filesError: error));
    }
  }

  Future<List<PatchFile>> commitFiles(String sha) async =>
      patchFiles(await _ask('github_files', {'sha': sha}));

  Future<void> comment(String text) => _send('github_comment', {'text': text});

  Future<void> reply(GithubThread thread, String text) => _send(
    'github_reply',
    {'comment': thread.comments.first.id, 'text': text},
  );

  Future<void> solve(GithubThread thread, {required bool solved}) =>
      _send('github_solve', {'thread': thread.id, 'solved': solved});

  /// [verdict]: "approve", "changes" or "comment". The drafts go with it.
  Future<void> review(String verdict, String text) async {
    await _send('github_review', {
      'sha': state.pull!.sha,
      'verdict': verdict,
      'text': text,
      'comments': [for (final d in state.drafts) d.toJson()],
    });
    _keep(const []);
  }

  Future<void> merge(String way) async {
    await _send('github_merge', {'sha': state.pull!.sha, 'method': way});
    if (_github.state.rows.containsKey(GithubList.merged)) {
      unawaited(_github.load(GithubList.merged));
    }
  }

  /// Replaces what waits on that line; empty text takes it away.
  void draft(LineDraft draft) => _keep([
    for (final d in state.drafts)
      if (d.path != draft.path || d.line != draft.line || d.old != draft.old) d,
    if (draft.text.isNotEmpty) draft,
  ]);

  void _keep(List<LineDraft> drafts) {
    _github.keepDrafts(root, number, drafts);
    emit(state.copyWith(drafts: drafts));
  }

  Future<void> _send(String type, Json what) async {
    if (state.sending) throw StateError('Tunggu kiriman sebelumnya selesai.');
    emit(state.copyWith(sending: true));
    try {
      await _ask(type, what);
    } finally {
      emit(state.copyWith(sending: false));
      unawaited(load());
      if (root == _github.state.root) {
        unawaited(_github.load(GithubList.pulls));
      }
    }
  }
}

List<PatchFile> patchFiles(Json reply) =>
    objects(reply['items']).map(PatchFile.fromJson).toList();
