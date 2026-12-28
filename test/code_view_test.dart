import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/core/components/code/code_view.dart';
import 'package:jarwo_terminal_mobile/presentation/usage/token_usage_screen.dart';

void main() {
  test('code is split into colored words per line', () {
    final lines = highlightLines(
      "final name = text(j, 'name'); // note\n/* a\nb */ return 42;",
      'dart',
      CodeColors.dark,
    );
    expect(lines, hasLength(3));
    final first = {for (final s in lines[0]) s.text: s.style!.color};
    expect(first['final'], CodeColors.dark.keyword);
    expect(first['text'], CodeColors.dark.function);
    expect(first["'name'"], CodeColors.dark.string);
    expect(first['// note'], CodeColors.dark.comment);
    // The block comment keeps its color on its second line.
    expect(lines[2].first.text, 'b */');
    expect(lines[2].first.style!.color, CodeColors.dark.comment);
    expect(
      lines[2].firstWhere((s) => s.text == '42').style!.color,
      CodeColors.dark.number,
    );
  });

  test('a hash starts a comment only where the language says so', () {
    Color? colorOf(String language) => highlightLines(
      '# x',
      language,
      CodeColors.dark,
    ).first.first.style!.color;
    expect(colorOf('python'), CodeColors.dark.comment);
    expect(colorOf('dart'), CodeColors.dark.plain);
    expect(languageOf(r'P:\a\remote.rs'), 'rust');
    expect(languageOf('x.bash'), 'shell');
  });

  test('token counts read in Indonesian units', () {
    expect(formatTokens(950), '950');
    expect(formatTokens(1234), '1,2 rb');
    expect(formatTokens(155600000), '155,6 jt');
    expect(formatTokens(1081654508), '1,08 M');
  });
}
