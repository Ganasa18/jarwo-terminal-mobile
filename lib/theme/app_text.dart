import 'package:flutter/material.dart';

/// The type of a page that is read: title 20, content 14.5, under it 13, a
/// code 12, and no other size.
///
/// The size says what a text is: the title, the content, or what stands under
/// it. Inside the content the weight says it: a heading is bold, the name of a
/// row half bold, text to read is regular. Sizes are before the text size the
/// owner chose in the settings of the phone.
abstract final class AppText {
  /// What the page is about. Once per page.
  static const title = TextStyle(
    fontSize: 20,
    height: 1.3,
    fontWeight: FontWeight.w700,
    letterSpacing: -.2,
  );

  /// Opens a part of the page.
  static const heading = TextStyle(
    fontSize: 14.5,
    height: 1.35,
    fontWeight: FontWeight.w700,
  );

  /// The name of a row or a step.
  static const name = TextStyle(
    fontSize: 14.5,
    height: 1.35,
    fontWeight: FontWeight.w600,
  );

  /// What is read; more room between the lines than in a name.
  static const body = TextStyle(
    fontSize: 14.5,
    height: 1.5,
    fontWeight: FontWeight.w400,
  );

  /// Under a title or a name: a state, who, how long.
  static TextStyle sub(BuildContext context) => TextStyle(
    fontSize: 13,
    height: 1.4,
    fontWeight: FontWeight.w400,
    color: Theme.of(context).colorScheme.onSurfaceVariant,
  );

  /// A code such as ISS-014.
  static TextStyle code(BuildContext context) =>
      sub(context).copyWith(fontFamily: 'monospace', fontSize: 12);
}
