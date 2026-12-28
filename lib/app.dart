import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:jarwo_terminal_mobile/bloc/activity/decision_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/github/github_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/locale/locale_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/theme/theme_cubit.dart';
import 'package:jarwo_terminal_mobile/core/services/alert/notification_service.dart';
import 'package:jarwo_terminal_mobile/core/services/alert/pipeline_alerts.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/injection/injector.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';
import 'package:jarwo_terminal_mobile/routing/route.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';

class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
  final _router = inject<AppRouter>();
  final _terminal = inject<TerminalCubit>();
  final _notifications = inject<NotificationService>();
  late final _routes = _router.config(
    // The app has no links from outside; it always starts at the tabs.
    deepLinkBuilder: (_) => DeepLink.defaultPath,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _notifications.start(open: _open, failed: _answerFailed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _notifications.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (_terminal.state.connected) {
        _terminal.refresh();
      } else {
        unawaited(_terminal.retryNow());
      }
    }
    _notifications.appVisible(state == AppLifecycleState.resumed);
  }

  /// A tapped notification opens its session, or its blueprint, over the
  /// current tab.
  void _open(String id) {
    final context = _router.navigatorKey.currentContext;
    if (context == null) return inject<ShellCubit>().openLater(id);
    _router.popUntilRoot();
    final blueprint = pipelineBlueprintOf(id);
    if (blueprint != null) {
      context.openBlueprint(blueprint);
    } else {
      context.openSession(id);
    }
  }

  void _answerFailed(Object error) {
    final context = _router.navigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    ScaffoldMessenger.maybeOf(
      context,
    )?.showSnackBar(SnackBar(content: Text(uiErrorText(context, error))));
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: _terminal),
      BlocProvider.value(value: inject<PipelineCubit>()),
      // Not lazy: an answer counts before Work was ever opened.
      BlocProvider.value(value: inject<DecisionCubit>()),
      BlocProvider.value(value: inject<GithubCubit>()),
      BlocProvider.value(value: inject<ShellCubit>()),
      BlocProvider.value(value: inject<LocaleCubit>()),
      BlocProvider.value(value: inject<ThemeCubit>()),
    ],
    child: Builder(
      builder: (context) => MaterialApp.router(
        title: 'Jarwo Terminal',
        locale: context.watch<LocaleCubit>().state.locale,
        localizationsDelegates: const [
          InterfaceLanguage.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: [
          for (final language in InterfaceLanguage.values) language.locale,
        ],
        debugShowCheckedModeBanner: false,
        theme: appTheme(Brightness.light),
        darkTheme: appTheme(Brightness.dark),
        themeMode: context.watch<ThemeCubit>().state,
        routerConfig: _routes,
      ),
    ),
  );
}
