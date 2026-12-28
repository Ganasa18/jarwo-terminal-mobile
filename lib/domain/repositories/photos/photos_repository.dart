import 'dart:typed_data';

/// What Android lets the app read: every photo, only the ones the owner
/// chose, nothing yet, or nothing until its settings are changed.
enum PhotoAccess { all, some, none, blocked }

/// The phone's own pictures, newest first, known by their Android id.
abstract interface class PhotosRepository {
  Future<PhotoAccess> access();

  /// Shows Android's question, and answers with what it allows from then on.
  Future<PhotoAccess> ask();
  Future<void> openSettings();
  Future<List<int>> page(int offset, int count);

  /// A JPEG about [size] pixels wide and high.
  Future<Uint8List> thumbnail(int id, int size);
}
