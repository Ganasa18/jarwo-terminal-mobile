import 'dart:async';

import 'package:jarwo_terminal_mobile/bloc/shell/shell_state.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/safe_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/settings/settings_repository.dart';

/// The open session, the pinned ones and the chosen workspace. It never
/// navigates; `routing/app_navigation.dart` keeps the page stack in step.
class ShellCubit extends SafeCubit<ShellState> {
  ShellCubit(this._settings) : super(const ShellState());

  final SettingsRepository _settings;
  bool _moved = false;
  int _chat = 0;
  String _prompt = '';
  bool _sendPrompt = false;

  /// Reads the last session and the pins; the session opens once listed.
  Future<void> restore() async {
    final active = await _settings.activeSession();
    final pinned = await _settings.pinnedSessions();
    emit(
      state.copyWith(
        restoreId: !_moved && state.active.isEmpty && active.isNotEmpty
            ? active
            : state.restoreId,
        pinned: {...state.pinned, ...pinned},
      ),
    );
  }

  /// The owner went elsewhere first: the last session stays closed.
  void cancelRestore() {
    _moved = true;
    if (state.restoreId != null) emit(state.copyWith(restoreId: null));
  }

  /// Opens [id] when the PC lists it, for a notification that starts the app.
  void openLater(String id) {
    _moved = true;
    emit(state.copyWith(restoreId: id));
  }

  /// Makes [id] the open session. Returns the chat page's number, for
  /// [chatClosed].
  int openSession(String id, {String prompt = '', bool send = false}) {
    _moved = true;
    _prompt = prompt;
    _sendPrompt = send;
    if (!state.chatOpen) _chat++;
    emit(state.copyWith(active: id, chatOpen: true, restoreId: null));
    unawaited(_settings.saveActiveSession(id));
    return _chat;
  }

  /// The owner left the chat page. The selection stays available in More but
  /// is not reopened on the next launch.
  void chatClosed(int chat) {
    if (chat != _chat || !state.chatOpen) return;
    emit(state.copyWith(chatOpen: false));
    unawaited(_settings.saveActiveSession(''));
  }

  /// After a session is forgotten: Chat goes back to its empty state.
  void closeSession(String id) {
    if (state.active != id) return;
    emit(state.copyWith(active: '', chatOpen: false));
    unawaited(_settings.saveActiveSession(''));
  }

  void togglePin(String id) {
    final pinned = {...state.pinned};
    if (!pinned.remove(id)) pinned.add(id);
    emit(state.copyWith(pinned: pinned));
    unawaited(_settings.savePinnedSessions(pinned.toList()));
  }

  /// The project of the tabs and, for Work, one of its sessions.
  void selectWorkspace(String path, {String session = ''}) =>
      emit(state.copyWith(workspace: path, workSession: session));

  void showWork(WorkView view) => emit(state.copyWith(work: view));

  /// The first prompt is used once, by the page built for that session.
  (String, bool) takeInitialPrompt(String id) {
    if (id != state.active) return ('', false);
    final prompt = (_prompt, _sendPrompt);
    _prompt = '';
    _sendPrompt = false;
    return prompt;
  }
}
