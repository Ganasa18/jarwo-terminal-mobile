import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:jarwo_terminal_mobile/app.dart';
import 'package:jarwo_terminal_mobile/bloc/activity/decision_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/github/github_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/locale/locale_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/theme/theme_cubit.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/activity/decision_repository_impl.dart';
import 'package:jarwo_terminal_mobile/injection/injector.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/routing/route.dart';

/// [home] alone with every page of the app one push away, or the tabs
/// themselves without a [home]. Without a [locale] no delegate is added and
/// the texts are Indonesian.
Widget testApp({
  TerminalCubit? terminal,
  PipelineCubit? pipeline,
  Widget? home,
  Locale? locale,
  ThemeData? theme,
  ThemeData? darkTheme,
  ThemeMode? themeMode,
  TransitionBuilder? builder,
}) {
  final router = home == null ? AppRouter() : _HomeRouter(home);
  return MultiBlocProvider(
    providers: [
      if (terminal != null) BlocProvider<TerminalCubit>.value(value: terminal),
      if (pipeline != null) BlocProvider<PipelineCubit>.value(value: pipeline),
      if (terminal != null && pipeline != null) ...[
        BlocProvider(
          create: (_) =>
              DecisionCubit(const DecisionRepositoryImpl(), terminal, pipeline),
        ),
        BlocProvider(create: (_) => GithubCubit(terminal, pipeline)),
      ],
      BlocProvider(
        create: (_) {
          final shell = ShellCubit(inject());
          unawaited(shell.restore());
          return shell;
        },
      ),
      BlocProvider(create: (_) => LocaleCubit(inject())),
      BlocProvider(create: (_) => ThemeCubit()),
    ],
    child: MaterialApp.router(
      locale: locale,
      localizationsDelegates: locale == null
          ? null
          : const [
              InterfaceLanguage.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
      supportedLocales: [
        for (final l in InterfaceLanguage.values)
          if (locale != null) l.locale,
        if (locale == null) const Locale('en', 'US'),
      ],
      theme: theme,
      darkTheme: darkTheme,
      themeMode: themeMode ?? ThemeMode.system,
      builder: builder,
      routerConfig: router.config(),
    ),
  );
}

/// The whole app as `main` starts it, connected through [terminal].
Future<Widget> wholeApp(TerminalCubit terminal) async {
  await inject.reset();
  setupInjector();
  inject.allowReassignment = true;
  inject.registerSingleton<TerminalCubit>(terminal);
  unawaited(inject<LocaleCubit>().restore());
  unawaited(inject<ShellCubit>().restore());
  return const App();
}

class _HomeRouter extends RootStackRouter {
  _HomeRouter(this.home);
  final Widget home;

  @override
  RouteType get defaultRouteType => const RouteType.material();

  @override
  List<AutoRoute> get routes => [
    NamedRouteDef(name: 'TestHome', initial: true, builder: (_, _) => home),
    ...AppRouter.tabPages(),
    ...AppRouter.fullScreenPages(),
  ];
}
