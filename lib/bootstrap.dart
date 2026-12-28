import 'dart:async';
import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Watches the cubits while developing, then runs the app. Uncaught errors
/// keep going to the system log, as Flutter does by itself.
Future<void> bootstrap(FutureOr<Widget> Function() builder) async {
  if (kDebugMode) Bloc.observer = const AppBlocObserver();
  runApp(await builder());
}

/// Names only, never the states: they hold terminal output, commands and
/// the PC's address.
class AppBlocObserver extends BlocObserver {
  const AppBlocObserver();

  @override
  void onCreate(BlocBase<dynamic> bloc) {
    super.onCreate(bloc);
    log('created', name: '${bloc.runtimeType}');
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    log(
      'error',
      name: '${bloc.runtimeType}',
      error: error,
      stackTrace: stackTrace,
    );
    super.onError(bloc, error, stackTrace);
  }

  @override
  void onClose(BlocBase<dynamic> bloc) {
    super.onClose(bloc);
    log('closed', name: '${bloc.runtimeType}');
  }
}
