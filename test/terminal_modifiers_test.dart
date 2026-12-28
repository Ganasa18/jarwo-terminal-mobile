import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/core/services/terminal/conpty.dart';

void main() {
  test('Ctrl and Alt change what a key sends', () {
    expect(withModifiers('c', ctrl: true), '\x03');
    expect(withModifiers('D', ctrl: true), '\x04');
    expect(withModifiers('[', ctrl: true), '\x1b');
    expect(withModifiers(' ', ctrl: true), '\x00');
    expect(withModifiers('b', alt: true), '\x1bb');
    expect(withModifiers('x', ctrl: true, alt: true), '\x1b\x18');
    expect(withModifiers('\x1b[A', ctrl: true), '\x1b[A');
    expect(withModifiers('ls'), 'ls');
  });
}
