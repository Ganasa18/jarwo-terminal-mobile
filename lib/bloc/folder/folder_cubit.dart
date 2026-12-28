import 'dart:async';

import 'package:jarwo_terminal_mobile/bloc/folder/folder_state.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/safe_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/pc_folder.dart';

/// Searches folders across the PC's workspaces, or walks into one.
class FolderCubit extends SafeCubit<FolderState> {
  FolderCubit(this._client)
    : super(FolderState(items: workspaceFolders(_client.state.workspaces)));

  final TerminalCubit _client;
  Timer? _debounce;
  int _request = 0;

  bool get canBrowse => _client.state.capabilities.contains('folders');

  /// Walks into [folder], or back to it when it is on the way here; null is
  /// the list of workspaces.
  void open(PcFolder? folder) {
    if (folder == null) {
      emit(state.copyWith(trail: const []));
    } else {
      final at = state.trail.indexWhere((f) => f.path == folder.path);
      emit(
        state.copyWith(
          trail: at >= 0
              ? state.trail.sublist(0, at + 1)
              : [...state.trail, folder],
        ),
      );
    }
    _list(folder);
  }

  /// One folder up; to the workspaces from the first.
  void up() =>
      open(state.trail.length > 1 ? state.trail[state.trail.length - 2] : null);

  /// Searches once the typing pauses; nothing typed lists this folder again.
  void search(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      final wanted = query.trim();
      if (wanted.isEmpty) {
        _list(state.here);
      } else {
        unawaited(_load(query: wanted));
      }
    });
  }

  void _list(PcFolder? folder) {
    if (folder == null) {
      emit(state.copyWith(items: workspaceFolders(_client.state.workspaces)));
    }
    unawaited(_load(path: folder?.path ?? ''));
  }

  Future<void> _load({String path = '', String query = ''}) async {
    if (!canBrowse) return;
    final request = ++_request;
    emit(state.copyWith(loading: true, error: null));
    try {
      final frame = await _client.request('folders', {
        'path': path,
        'query': query,
      }, const Duration(seconds: 20));
      if (request != _request) return;
      emit(
        state.copyWith(
          loading: false,
          items: [
            for (final j in objects(frame['items'])) PcFolder.fromJson(j),
          ],
        ),
      );
    } on Object catch (error) {
      if (request == _request) {
        emit(state.copyWith(loading: false, error: error));
      }
    }
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
