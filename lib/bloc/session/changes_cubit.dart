import 'package:jarwo_terminal_mobile/bloc/session/changes_state.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/safe_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/changed_file.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/pc/pc_client.dart';

/// The changes of one session's folder. Read-only: nothing here changes the
/// repository.
class ChangesCubit extends SafeCubit<ChangesState> {
  ChangesCubit(this._pc, this.session) : super(const ChangesState());

  final PcClient _pc;
  final String session;

  bool _reading = false;
  Future<void> load({bool quiet = false}) async {
    if (_reading) return;
    _reading = true;
    if (!quiet) emit(state.copyWith(loading: true, error: null));
    try {
      final data = await _pc.request('files', {'id': session});
      if (quiet && state.open.isNotEmpty) return;
      emit(
        state.copyWith(
          loading: false,
          error: null,
          open: const {},
          files: ChangedFile.list(data['changes']),
          diffs: const {},
        ),
      );
    } on Object catch (error) {
      if (!quiet || state.files.isEmpty) {
        emit(state.copyWith(loading: false, error: error));
      }
    } finally {
      _reading = false;
    }
  }

  /// Opens or closes a file; its diff is fetched the first time.
  Future<void> toggle(String path) async {
    if (state.open.contains(path)) {
      emit(state.copyWith(open: {...state.open}..remove(path)));
      return;
    }
    emit(state.copyWith(open: {...state.open, path}));
    final known = state.diffs[path];
    if (known != null && known.error == null) return;
    // Not const: a reload meanwhile drops this one, told by identity.
    // ignore: prefer_const_constructors
    final asked = FileDiff(loading: true);
    emit(state.copyWith(diffs: {...state.diffs, path: asked}));
    FileDiff diff;
    try {
      final data = await _pc.request('file_diff', {
        'id': session,
        'path': path,
      });
      diff = FileDiff(
        binary: data['binary'] == true,
        truncated: data['truncated'] == true,
        hunks: parseHunks(text(data, 'patch')),
      );
    } on Object catch (error) {
      diff = FileDiff(error: error);
    }
    if (!identical(state.diffs[path], asked)) return;
    emit(state.copyWith(diffs: {...state.diffs, path: diff}));
  }
}
