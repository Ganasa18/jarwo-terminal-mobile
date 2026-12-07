import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/presentation/chat_view.dart';

void main() {
  test(
    'explicit retry reloads a failed screenshot without repeating normal reads',
    () async {
      var calls = 0;
      final images = ChatImages((_) async {
        calls++;
        return calls == 1 ? null : Uint8List.fromList([1, 2]);
      });
      expect(await images.load('preview.png'), isNull);
      expect(await images.load('preview.png'), isNull);
      expect(calls, 1);
      expect(await images.retry('preview.png'), [1, 2]);
      expect(images.cached('preview.png'), [1, 2]);
      expect(calls, 2);
    },
  );
}
