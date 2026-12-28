import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:jarwo_terminal_mobile/bloc/locale/locale_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_state.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/services/alert/pipeline_alerts.dart';
import 'package:jarwo_terminal_mobile/core/services/alert/session_alerts.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/infrastructure/services/background_service.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';

/// Android notifications for what needs the owner while the app is out of
/// view, and the background service that keeps the PC connection alive.
class NotificationService {
  NotificationService({
    required TerminalCubit terminal,
    required PipelineCubit pipeline,
    required LocaleCubit locale,
  }) : _terminal = terminal,
       _pipeline = pipeline,
       _locale = locale;

  final TerminalCubit _terminal;
  final PipelineCubit _pipeline;
  final LocaleCubit _locale;

  /// Set by [start]: what a tapped notification does in the app.
  void Function(String id) _open = (_) {};
  void Function(Object error) _failed = (_) {};

  final _subscriptions = <StreamSubscription<void>>[];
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

  InterfaceLanguage get _language => _locale.state;
  bool get _english => _language == InterfaceLanguage.english;

  /// [open] shows the session (or blueprint) of a tapped notification;
  /// [failed] tells that an answer given in a notification did not arrive.
  void start({
    required void Function(String id) open,
    required void Function(Object error) failed,
  }) {
    _open = open;
    _failed = failed;
    _subscriptions.addAll([
      _terminal.stream.listen(_watchState),
      _terminal.activity.listen(_watchActivity),
      _pipeline.stream.listen(_watchPipeline),
      // The notifications are in the same language as the app.
      _locale.stream.listen((_) => _watchState(_terminal.state)),
    ]);
    _watchState(_terminal.state);
    BackgroundService.onOpen(_open, action: _notificationAction);
    // The navigator exists only after the first frame.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => unawaited(
        BackgroundService.initialAction().then((action) {
          if (action != null) _notificationAction(action);
        }),
      ),
    );
  }

  void stop() {
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
    _subscriptions.clear();
    for (final timer in _pendingAsk.values) {
      timer.cancel();
    }
    _pendingAsk.clear();
  }

  /// Nothing notifies while the owner looks at the app.
  void appVisible(bool visible) {
    _visible = visible;
    if (visible) _watchState(_terminal.state);
  }

  void _watchActivity(Json event) {
    if (_visible || !_terminal.state.connected) return;
    final id = text(event, 'id');
    final session = _terminal.state.session(id);
    if (session == null) return;
    unawaited(
      BackgroundService.notify(
        id,
        _terminal.state.sessionTitle(session, english: _english),
        text(event, 'text'),
        kind: text(event, 'kind'),
      ),
    );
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
            final latest = _terminal.state;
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
            !p.actionableAt(DateTime.now().millisecondsSinceEpoch)) {
          continue;
        }
        unawaited(() async {
          await BackgroundService.clear(p.sessionId);
          if (_visible ||
              !_terminal.state.connected ||
              _terminal.state.permissionFor(p.sessionId)?.permissionId !=
                  p.permissionId) {
            return;
          }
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
          if (shown && _terminal.state.connected) {
            _terminal.acknowledgePermission(p);
          }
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
    if (state.connected) {
      _hookRequests = state.permissions.map((p) => p.permissionId).toSet();
    }
    _asking = asking;
  }

  void _notificationAction(Map<String, dynamic> action) {
    final id = action['id'];
    if (id is! String || id.isEmpty) return;
    _open(id);
    final state = _terminal.state;
    final permission = state.permissionFor(id);
    // A cold start or stale notification opens the session for a fresh check.
    if (!state.connected ||
        permission == null ||
        permission.permissionId != action['permission_id']) {
      return;
    }
    final decision = action['decision'];
    if (decision != 'allow' && decision != 'deny') return;
    unawaited(
      _terminal
          .answerPermission(permission, decision as String)
          .catchError((Object error) => _failed(error)),
    );
  }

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
}
