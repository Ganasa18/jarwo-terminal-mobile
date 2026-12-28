import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

class PendingImage {
  const PendingImage(this.name, this.mime, this.bytes);

  final String name, mime;
  final Uint8List bytes;
}

/// A document in the message box: a copy on this phone still to be sent, or
/// one that already is on the PC ([remote]).
class PendingFile {
  PendingFile(this.name, this.size, {this.local = '', this.remote = ''});

  final String name, local;
  final int size;
  String remote;

  /// How much of it the PC has, 0 to 1; null while nothing is being sent.
  double? progress;

  /// Its copy in the cache is of no more use.
  void discard() {
    if (local.isEmpty) return;
    unawaited(File(local).delete().then((_) {}, onError: (Object _) {}));
  }
}
