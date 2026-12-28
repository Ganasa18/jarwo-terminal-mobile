import 'package:jarwo_terminal_mobile/core/services/terminal/conpty.dart';
import 'package:test/test.dart';

void main() {
  test('modifyOtherKeys is dropped, not run as underline + faint', () {
    expect(terminalSafe('a\x1b[>4;2mb\x1b[>4m'), 'ab');
  });

  test('colon SGR is rewritten with semicolons', () {
    expect(terminalSafe('\x1b[38:2::10:20:30m'), '\x1b[38;2;10;20;30m');
    expect(terminalSafe('\x1b[1;4:3m'), '\x1b[1;4m');
    expect(terminalSafe('\x1b[4:0m'), '\x1b[24m');
    expect(terminalSafe('x\x1b[58:5:9my'), 'xy');
  });

  test('ordinary output is untouched', () {
    const data = '\x1b[1;31mred\x1b[0m \x1b[?25h';
    expect(terminalSafe(data), data);
  });
}
