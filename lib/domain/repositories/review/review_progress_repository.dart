/// Which changed files of a turn the owner has already looked at.
abstract interface class ReviewProgressRepository {
  Future<List<String>> reviewed(String session, String turn);
  Future<void> save(String session, String turn, List<String> paths);
}
