import 'package:flutter/services.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/attachment.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';

const _imageChannel = MethodChannel('id.jarwo.terminal/images');
const _maxImageBytes = 10 * 1024 * 1024;

/// What Android's side says, in English.
const _english = {
  'Pemilih gambar masih terbuka.': 'The image picker is still open.',
  'Aplikasi kamera/galeri tidak ditemukan.': 'No camera or gallery app found.',
  'Izin kamera ditolak.': 'Camera permission was denied.',
  'Clipboard tidak berisi gambar.': 'There is no image on the clipboard.',
  'Gambar clipboard tidak bisa dibaca.':
      'Could not read the image on the clipboard.',
  'Foto tidak tersimpan.': 'The photo was not saved.',
  'Gambar tidak bisa dibaca.': 'Could not read the image.',
  'File yang dipilih bukan gambar.': 'The chosen file is not an image.',
  'Ukuran gambar maksimal 10 MB.': 'Images can be up to 10 MB.',
  'Gambar tidak bisa dibuka.': 'Could not open the image.',
  'Ukuran gambar terlalu besar.': 'The image is too large.',
};

/// Pictures the owner picks on Android (`takePhoto`, `pickImages`…), or the
/// photos [ids] of its own strip (`readPhotos`), at most [room]. Null when they cancel; a [StateError] says what went wrong.
Future<(List<PendingImage>, int picked)?> pickPhoneImages(
  String method,
  int room,
  InterfaceLanguage language, {
  List<int> ids = const [],
}) async {
  try {
    final value = await _imageChannel.invokeMethod<Object?>(method, {
      'max': room,
      if (ids.isNotEmpty) 'ids': ids,
    });
    if (value == null) return null;
    final picked = value is List ? value : [value];
    final added = <PendingImage>[];
    for (final item in picked.take(room)) {
      if (item is! Map) {
        throw StateError(
          language.text(
            'Data gambar dari Android tidak valid.',
            'Android returned invalid image data.',
          ),
        );
      }
      final bytes = item['bytes'];
      if (bytes is! Uint8List || bytes.isEmpty) {
        throw StateError(
          language.text(
            'Gambar kosong atau tidak bisa dibaca.',
            'The image is empty or unreadable.',
          ),
        );
      }
      if (bytes.length > _maxImageBytes) {
        throw StateError(
          language.text(
            'Ukuran gambar maksimal 10 MB.',
            'Images can be up to 10 MB.',
          ),
        );
      }
      added.add(
        PendingImage(
          item['name'] is String ? item['name'] as String : 'gambar-hp.jpg',
          item['mime'] is String ? item['mime'] as String : 'image/jpeg',
          bytes,
        ),
      );
    }
    return (added, picked.length);
  } on PlatformException catch (error) {
    if (error.code == 'cancelled') return null;
    final english = _english[error.message];
    throw StateError(
      english != null
          ? language.text(error.message!, english)
          : language.text(
              'Gambar tidak bisa dibuka.',
              'Could not open the image.',
            ),
    );
  } on MissingPluginException {
    throw StateError(
      language.text(
        'Lampiran gambar tersedia di Android.',
        'Image attachments are available on Android.',
      ),
    );
  }
}
