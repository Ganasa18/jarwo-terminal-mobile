import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:jarwo_terminal_mobile/core/services/terminal/cli_panel.dart';
import 'package:jarwo_terminal_mobile/core/services/terminal/screen_reader.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/attachment.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/queued_message.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';

part 'session_state.freezed.dart';

/// The views of one session. [changes] is a page of its own.
enum SessionView { chat, terminal, summary, changes, documents }

/// What a session page shows of its CLI. `equal: false`: the queue and the
/// command panel change in place.
@Freezed(equal: false, makeCollectionsUnmodifiable: false)
abstract class SessionState with _$SessionState {
  const factory SessionState({
    @Default(SessionView.chat) SessionView view,

    /// The CLI's transcript, when Buddy can read it; otherwise the screen.
    List<ChatItem>? transcript,
    @Default(<ChatItem>[]) List<ChatItem> screenItems,
    @Default(ScreenInfo()) ScreenInfo info,

    /// Whether [info] is newer than the PC's last word on the session.
    @Default(false) bool screenCurrent,

    /// Last model the screen named; the banner scrolls away, the model stays.
    @Default('') String model,

    /// Sent while the agent worked: the CLI holds them until its turn ends.
    @Default(<QueuedMessage>[]) List<QueuedMessage> queued,

    /// The CLI command sent from here whose output is shown as a card.
    CliPanel? panel,

    /// The terminal's used width.
    @Default(80) int cols,

    /// Sticky modifiers for the next terminal key, and the terminal's keys.
    @Default(false) bool ctrl,
    @Default(false) bool alt,
    @Default(true) bool moreKeys,

    // The message being written.
    @Default(<PendingImage>[]) List<PendingImage> images,
    @Default(<PendingFile>[]) List<PendingFile> files,
    @Default(false) bool sending,

    /// Counts the messages sent, for the chat to scroll down.
    @Default(0) int sent,

    /// A session command (stop, restart) is on its way.
    @Default(false) bool commandPending,

    // The summary view.
    @Default(false) bool loading,
    Object? loadError,
    @Default('') String markdown,
    @Default(false) bool summaryTruncated,
  }) = _SessionState;

  const SessionState._();

  List<ChatItem> get items => transcript ?? screenItems;

  /// A working line on the screen counts while the PC has said nothing. Once
  /// it says idle the line is an old one, also when the terminal redraws it.
  bool isBusy(TerminalSession? session) =>
      session?.alive == true &&
      (session?.status == 'busy' ||
          session?.status != 'idle' && screenCurrent && info.status.isNotEmpty);
}
