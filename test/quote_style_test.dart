import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/core/components/code/code_view.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('quote draws on a quiet card ($brightness)', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: terminalTheme(brightness),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                final theme = Theme.of(context);
                return MarkdownBody(
                  data: '> a quoted command',
                  styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
                    blockquoteDecoration: quoteDecoration(theme.colorScheme),
                  ),
                );
              },
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      final scheme = terminalTheme(brightness).colorScheme;
      final box = tester
          .widgetList<DecoratedBox>(find.byType(DecoratedBox))
          .map((d) => d.decoration)
          .whereType<BoxDecoration>()
          .firstWhere((d) => d.border != null);
      expect(box.color, scheme.surfaceContainerHigh);
      expect(box.color, isNot(Colors.blue.shade100));
    });
  }
}
