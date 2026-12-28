import 'dart:async';

import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/load_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/safe_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/github/github.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/pc/pc_client.dart';

const _patience = Duration(minutes: 1);

/// One issue and what was said about it. Reading again keeps what is shown.
class IssueCubit extends SafeCubit<LoadState<GithubIssue>> {
  IssueCubit(this._pc, this.root, this.number)
    : super(const LoadState.loading()) {
    unawaited(load());
  }

  final PcClient _pc;
  final String root;
  final int number;

  Future<void> load() async {
    try {
      final reply = await _pc.request('github_issue', {
        'root': root,
        'number': number,
      }, _patience);
      emit(
        LoadState.ready(
          GithubIssue.fromJson(
            reply['issue'] is Json ? reply['issue'] as Json : const {},
          ),
        ),
      );
    } on Object catch (error) {
      if (state is! Ready<GithubIssue>) emit(LoadState.failed(error));
    }
  }

  Future<void> comment(String text) async {
    try {
      await _pc.request('github_comment', {
        'root': root,
        'number': number,
        'text': text,
      }, _patience);
    } finally {
      unawaited(load());
    }
  }
}
