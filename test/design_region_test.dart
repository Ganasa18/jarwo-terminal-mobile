import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/design.dart';

void main() {
  test('a region is told in percent and original pixels', () {
    const region = DesignRegion(.1, .5, .8, .125);
    expect(
      region.describe(const DesignImage('gelap', 'a.png', 1080, 2400)),
      'area kiri 10%, atas 50%, lebar 80%, tinggi 13% '
      '(piksel x 108, y 1200, 864×300 dari 1080×2400)',
    );
    expect(
      region.describe(const DesignImage('gelap', 'a.png', 0, 0)),
      'area kiri 10%, atas 50%, lebar 80%, tinggi 13%',
    );
  });
}
