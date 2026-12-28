import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_state.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/services/alert/pipeline_alerts.dart';
import 'package:jarwo_terminal_mobile/core/services/alert/session_alerts.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/pipeline/demo_pipeline_repository.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/pipeline/pipeline_repository_impl.dart';
import 'package:jarwo_terminal_mobile/infrastructure/services/background_service.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/main/main_screen.dart';
import 'package:jarwo_terminal_mobile/routing/route.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

class JarwoApp extends StatefulWidget {
  const JarwoApp({super.key, required this.client});
  final TerminalCubit client;
  @override
  State<JarwoApp> createState() => _JarwoAppState();
}

class _JarwoAppState extends State<JarwoApp> with WidgetsBindingObserver {
  static const _languageKey = 'jarwo_terminal.interface_language';

  ThemeMode _theme = ThemeMode.system;
  InterfaceLanguage _language = InterfaceLanguage.indonesian;
  bool _languageSelected = false;
  bool get _english => _language == InterfaceLanguage.english;
  final _navigator = GlobalKey<NavigatorState>();
  final _shell = GlobalKey<MainScreenState>();

  /// Sample Pipeline data until the PC supports it:
  /// `--dart-define=JARWO_PIPELINE_DEMO=true`.
  static const _pipelineDemo = bool.fromEnvironment('JARWO_PIPELINE_DEMO');
  late final PipelineCubit _pipeline = PipelineCubit(
    _pipelineDemo ? DemoPipelineRepository() : PipelineRepositoryImpl(widget.client),
    widget.client,
  );
  StreamSubscription<TerminalState>? _watch;
  StreamSubscription<Json>? _activityWatch;
  StreamSubscription<PipelineState>? _pipelineWatch;
  final _pipelineAlerts = PipelineAlerts();
  List<BlueprintSummary>? _seenBlueprints;
  List<InterviewQuestion>? _seenQuestions;
  bool _visible = true, _serviceOn = false;
  String _serviceText = '';

  /// Sessions asking for permission, as last seen: only a new ask notifies.
  Set<String> _asking = {};
  Set<String> _hookRequests = {};
  final _alerts = SessionAlerts();
  final _permissionAlerts = PermissionAlerts();
  final Map<String, Timer> _pendingAsk = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_restoreLanguage());
    _watch = widget.client.stream.listen(_watchState);
    _activityWatch = widget.client.activity.listen((event) {
      if (_visible || !widget.client.state.connected) return;
      final id = text(event, 'id');
      final session = widget.client.state.session(id);
      if (session == null) return;
      unawaited(
        BackgroundService.notify(
          id,
          widget.client.state.sessionTitle(session, english: _english),
          text(event, 'text'),
          kind: text(event, 'kind'),
        ),
      );
    });
    _watchState(widget.client.state);
    _pipelineWatch = _pipeline.stream.listen(_watchPipeline);
    BackgroundService.onOpen(_openSession, action: _notificationAction);
    // The navigator exists only after the first frame.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(
        BackgroundService.initialAction().then((action) {
          if (action != null) _notificationAction(action);
        }),
      ),
    );
  }

  Future<void> _restoreLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final language = InterfaceLanguage.fromCode(
        prefs.getString(_languageKey),
      );
      if (mounted && !_languageSelected && _language != language) {
        setState(() => _language = language);
      }
    } on Exception {
      // The interface keeps its default language if preferences are unavailable.
    }
  }

  Future<void> _selectLanguage(InterfaceLanguage language) async {
    _languageSelected = true;
    setState(() => _language = language);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_languageKey, language.code);
      // The notifications are in the same language.
      _watchState(widget.client.state);
    } on Exception {
      // Continue using the selected language for this app session.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_pipeline.close());
    unawaited(_watch?.cancel());
    unawaited(_activityWatch?.cancel());
    unawaited(_pipelineWatch?.cancel());
    for (final timer in _pendingAsk.values) {
      timer.cancel();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _visible = state == AppLifecycleState.resumed;
    if (state == AppLifecycleState.resumed) {
      if (widget.client.state.connected) {
        widget.client.refresh();
      } else {
        unawaited(widget.client.retryNow());
      }
      _watchState(widget.client.state);
    }
  }

  /// Keeps the background service in step with the connection and posts a
  /// notification when a session starts asking while the app is out of view.
  void _watchState(TerminalState state) {
    final freshPermissions = _permissionAlerts.update(
      state.connected,
      state.permissions.map((p) => p.permissionId),
    );
    if (!state.connected) {
      _alerts.disconnect();
      for (final timer in _pendingAsk.values) {
        timer.cancel();
      }
      _pendingAsk.clear();
    }
    if (state.phase == ConnectionPhase.unpaired) {
      if (_serviceOn) unawaited(BackgroundService.stop());
      _serviceOn = false;
      for (final id in _asking) {
        unawaited(BackgroundService.clear(id));
      }
      _asking = {};
      for (final id in _hookRequests) {
        unawaited(BackgroundService.clear('permission:$id'));
      }
      _hookRequests = {};
      return;
    }
    final text = state.connected
        ? _language.text(
            'Tersambung ke ${state.pc.isEmpty ? 'PC' : state.pc}',
            'Connected to ${state.pc.isEmpty ? 'PC' : state.pc}',
          )
        : _language.text(
            'Menyambungkan ulang ke PC…',
            'Reconnecting to the PC…',
          );
    if (!_serviceOn && state.connected && _visible) {
      _serviceOn = true;
      _serviceText = text;
      unawaited(BackgroundService.requestPermission());
      unawaited(
        BackgroundService.start(text).then((started) {
          if (!started) _serviceOn = false;
        }),
      );
    } else if (_serviceOn && text != _serviceText) {
      _serviceText = text;
      unawaited(BackgroundService.status(text));
    }

    final asking = {
      for (final s in state.sessions)
        if (s.status == 'ask') s.id,
    };
    for (final id in _asking.difference(asking)) {
      _pendingAsk.remove(id)?.cancel();
      unawaited(BackgroundService.clear(id));
    }
    final events = state.connected
        ? _alerts.update(state.sessions)
        : <SessionAlert>[];
    if (!_visible && state.connected) {
      for (final event in events) {
        final s = event.session;
        if (state.permissionFor(s.id) != null) continue;
        final label = switch (event.kind) {
          AlertKind.question => _language.text(
            'Menunggu jawaban',
            'Waiting for an answer',
          ),
          AlertKind.done => _language.text('Selesai', 'Done'),
          AlertKind.error => _language.text(
            'Terjadi kesalahan',
            'Something went wrong',
          ),
        };
        if (event.kind == AlertKind.question) {
          _pendingAsk.remove(s.id)?.cancel();
          _pendingAsk[s.id] = Timer(const Duration(milliseconds: 300), () {
            _pendingAsk.remove(s.id);
            final latest = widget.client.state;
            if (!_visible &&
                latest.connected &&
                latest.session(s.id)?.status == 'ask' &&
                latest.permissionFor(s.id) == null) {
              unawaited(
                BackgroundService.notify(
                  s.id,
                  latest.sessionTitle(s, english: _english),
                  s.detail.isEmpty ? label : '$label · ${s.detail}',
                ),
              );
            }
          });
          continue;
        }
        unawaited(
          BackgroundService.notify(
            s.id,
            state.sessionTitle(s, english: _english),
            s.detail.isEmpty ? label : '$label · ${s.detail}',
            kind: event.kind.name,
          ),
        );
      }
      for (final p in state.permissions) {
        _pendingAsk.remove(p.sessionId)?.cancel();
        if (!freshPermissions.contains(p.permissionId) ||
            !p.actionableAt(DateTime.now().millisecondsSinceEpoch))
          continue;
        unawaited(() async {
          await BackgroundService.clear(p.sessionId);
          if (_visible ||
              !widget.client.state.connected ||
              widget.client.state.permissionFor(p.sessionId)?.permissionId !=
                  p.permissionId)
            return;
          final session = state.session(p.sessionId);
          final shown = await BackgroundService.notify(
            p.sessionId,
            session == null
                ? _language.text(
                    'Agen minta izin',
                    'An agent asks for permission',
                  )
                : state.sessionTitle(session, english: _english),
            p.command.isEmpty
                ? _language.text(
                    '${p.tool} meminta izin',
                    '${p.tool} asks for permission',
                  )
                : p.command,
            kind: 'permission',
            permissionId: p.permissionId,
            options: p.options,
          );
          if (shown && widget.client.state.connected)
            widget.client.acknowledgePermission(p);
        }());
      }
    }
    if (state.connected)
      for (final id in _hookRequests.difference(
        state.permissions.map((p) => p.permissionId).toSet(),
      )) {
        // Hook notifications have their own tag, so a completion is not erased.
        unawaited(BackgroundService.clear('permission:$id'));
      }
    if (state.connected)
      _hookRequests = state.permissions.map((p) => p.permissionId).toSet();
    _asking = asking;
  }

  void _notificationAction(Map<String, dynamic> action) {
    final id = action['id'];
    if (id is! String || id.isEmpty) return;
    _openSession(id);
    final state = widget.client.state;
    final permission = state.permissionFor(id);
    // A cold start or stale notification opens the session for a fresh check.
    if (!state.connected ||
        permission == null ||
        permission.permissionId != action['permission_id'])
      return;
    final decision = action['decision'];
    if (decision != 'allow' && decision != 'deny') return;
    unawaited(
      widget.client.answerPermission(permission, decision as String).catchError(
        (Object error) {
          final context = _navigator.currentContext;
          if (context != null && context.mounted) {
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              SnackBar(content: Text(uiErrorText(context, error))),
            );
          }
        },
      ),
    );
  }

  /// A tapped notification opens the session over the current tab.
  /// An interview question or a tied review while the app is away: a
  /// notification that opens the blueprint (docs/PIPELINE_TERMINAL_INTEGRATION.md).
  void _watchPipeline(PipelineState state) {
    if (identical(state.blueprints, _seenBlueprints) &&
        identical(state.questions, _seenQuestions)) {
      return;
    }
    _seenBlueprints = state.blueprints;
    _seenQuestions = state.questions;
    final change = _pipelineAlerts.update(
      state.blueprints,
      state.questions,
      english: _english,
    );
    for (final name in change.resolved) {
      unawaited(BackgroundService.clear('$pipelineTagPrefix$name'));
    }
    if (_visible || !state.online || state.demo) return;
    for (final alert in change.fresh) {
      unawaited(BackgroundService.notify(alert.tag, alert.title, alert.text));
    }
  }

  void _openSession(String id) {
    final navigator = _navigator.currentState;
    if (navigator == null) return;
    navigator.popUntil((route) => route.isFirst);
    final blueprint = pipelineBlueprintOf(id);
    if (blueprint != null) {
      final context = _navigator.currentContext;
      if (context != null) AppRoutes.openBlueprint(context, blueprint);
      return;
    }
    final shell = _shell.currentState;
    if (shell != null) {
      shell.openSession(id);
    } else {
      unawaited(navigator.push<void>(AppRoutes.session(id)));
    }
  }

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider.value(value: widget.client),
      BlocProvider.value(value: _pipeline),
    ],
    child: MaterialApp(
      title: 'Jarwo Terminal',
      locale: _language.locale,
      localizationsDelegates: const [
        InterfaceLanguage.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: [
        for (final language in InterfaceLanguage.values) language.locale,
      ],
      navigatorKey: _navigator,
      debugShowCheckedModeBanner: false,
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      themeMode: _theme,
      home: MainScreen(
        key: _shell,
        themeMode: _theme,
        languageButton: PopupMenuButton<InterfaceLanguage>(
          tooltip: _language.text('Bahasa', 'Language'),
          icon: const Icon(Icons.language),
          onSelected: (language) => unawaited(_selectLanguage(language)),
          itemBuilder: (context) => [
            for (final language in InterfaceLanguage.values)
              CheckedPopupMenuItem(
                value: language,
                checked: _language == language,
                child: Text(language.label),
              ),
          ],
        ),
        onToggleTheme: () => setState(() {
          final dark =
              _theme == ThemeMode.dark ||
              (_theme == ThemeMode.system &&
                  WidgetsBinding
                          .instance
                          .platformDispatcher
                          .platformBrightness ==
                      Brightness.dark);
          _theme = dark ? ThemeMode.light : ThemeMode.dark;
        }),
      ),
    ),
  );
}
