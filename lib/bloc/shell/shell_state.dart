import 'package:freezed_annotation/freezed_annotation.dart';

part 'shell_state.freezed.dart';

/// What the tabs, the session drawer and the open chat share.
@freezed
abstract class ShellState with _$ShellState {
  const factory ShellState({
    /// The session shown in Chat, or empty.
    @Default('') String active,
    @Default(<String>{}) Set<String> pinned,

    /// A workspace path, or empty for every workspace.
    @Default('') String workspace,

    /// Whether the chat page is on the stack: no bottom bar, no drawer swipe.
    @Default(false) bool chatOpen,

    /// A session to open as soon as the PC lists it.
    String? restoreId,
  }) = _ShellState;
}
