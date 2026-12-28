/// Unsent message text per session, kept on the phone so it survives the
/// app being closed. Pictures are too large for this and stay in memory.
abstract interface class DraftRepository {
  Future<String> read(String session);
  Future<void> write(String session, String text);
}
