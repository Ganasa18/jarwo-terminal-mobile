import 'package:freezed_annotation/freezed_annotation.dart';

part 'shell_state.freezed.dart';

/// The views of the Work tab, in the order of its switch.
enum WorkView { inbox, tasks }

/// What the tabs, the session drawer and the open chat share.
@freezed
abstract class ShellState with _$ShellState {
  const factory ShellState({
    /// The session shown in Chat, or empty.
    @Default('') String active,
    @Default(<String>{}) Set<String> pinned,

    /// A workspace path, or empty for every workspace.
    @Default('') String workspace,

    /// Work shows only this session of the workspace; empty for all of them.
    @Default('') String workSession,

    @Default(WorkView.inbox) WorkView work,

    /// Whether the chat page is on the stack: no bottom bar, no drawer swipe.
    @Default(false) bool chatOpen,

    /// A session to open as soon as the PC lists it.
    String? restoreId,
  }) = _ShellState;
}
