import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart';

void main() {
  test('hunks keep old and new line numbers', () {
    const patch = r'''diff --git a/lib/a.dart b/lib/a.dart
index 1..2 100644
--- a/lib/a.dart
+++ b/lib/a.dart
@@ -16,4 +16,5 @@ class A {
 Future saveDraft(
-  String draft,
+  String sessionId,
+  String text,
 ) async {
@@ -40,2 +41,1 @@
-old
 same
\ No newline at end of file
''';
    final hunks = parseHunks(patch);
    expect(hunks, hasLength(2));
    final first = hunks.first;
    expect(first.header, startsWith('@@ -16,4 +16,5 @@'));
    expect(first.added, 2);
    expect(first.removed, 1);
    expect(
      [for (final l in first.lines) (l.mark, l.oldNo, l.newNo)],
      [(' ', 16, 16), ('-', 17, 0), ('+', 0, 17), ('+', 0, 18), (' ', 18, 19)],
    );
    expect(
      [for (final l in hunks.last.lines) (l.mark, l.oldNo, l.newNo)],
      [('-', 40, 0), (' ', 41, 41), (r'\', 0, 0)],
    );
  });

  test('a patch without hunks has none', () {
    expect(parseHunks(''), isEmpty);
    expect(parseHunks('Binary files a/x.png and b/x.png differ'), isEmpty);
  });
}
