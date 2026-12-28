import 'dart:async';

import 'package:jarwo_terminal_mobile/injection/injector.dart';

/// Pages find their repositories the way they do in the app.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setupInjector();
  await testMain();
}
