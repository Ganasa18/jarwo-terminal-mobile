import 'dart:async';

import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/app.dart';
import 'package:jarwo_terminal_mobile/bloc/locale/locale_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bootstrap.dart';
import 'package:jarwo_terminal_mobile/injection/injector.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  setupInjector();
  unawaited(inject<LocaleCubit>().restore());
  unawaited(inject<ShellCubit>().restore());
  await bootstrap(() => const App());
  unawaited(inject<TerminalCubit>().restore());
}
