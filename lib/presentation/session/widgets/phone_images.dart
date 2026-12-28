import 'package:flutter/services.dart';

import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/composer.dart';

const _imageChannel = MethodChannel('id.jarwo.terminal/images');
const _maxImageBytes = 10 * 1024 * 1024;

/// Pictures the owner picks on Android (`camera`, `gallery`…), at most
/// [room]. Null when they cancel; a [StateError] says what went wrong.
Future<(List<PendingImage>, int picked)?> pickPhoneImages(
  String method,
  int room,
  InterfaceLanguage language,
) async {
  try {
    final value = await _imageChannel.invokeMethod<Object?>(method, {
      'max': room,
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
    throw StateError(
      error.message ??
          language.text(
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
