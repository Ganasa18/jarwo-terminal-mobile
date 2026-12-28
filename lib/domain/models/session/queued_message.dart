import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';

/// Sent from this phone while the agent worked; the CLI holds it.
class QueuedMessage {
  QueuedMessage(
    this.message,
    this.imageCount,
    this.fileCount,
    this.payload,
    this.occurrence,
    this.screenSeen,
  );

  final String message, payload;
  final int imageCount, fileCount, occurrence;

  /// Copies of the message the screen showed as the owner's before it was
  /// sent: one more confirms it when the CLI has no readable transcript.
  final int screenSeen;

  /// The CLI holds a queued message until its turn ends: the wait for proof
  /// starts there, not at the send, so a long turn is no failure.
  int _checksLeft = 10;
  bool turnEnded = false;
  bool get overdue => _checksLeft <= 0;

  void endTurn() {
    if (turnEnded) return;
    turnEnded = true;
    _checksLeft = 10;
  }

  /// One poll (every 3 s) went by without proof; true once that is too long.
  bool missed() => --_checksLeft == 0;

  String label(InterfaceLanguage language) => message.isNotEmpty
      ? message
      : [
          if (imageCount > 0)
            language.text(
              '$imageCount gambar',
              '$imageCount ${imageCount == 1 ? 'image' : 'images'}',
            ),
          if (fileCount > 0)
            language.text(
              '$fileCount file',
              '$fileCount ${fileCount == 1 ? 'file' : 'files'}',
            ),
        ].join(', ');
}
