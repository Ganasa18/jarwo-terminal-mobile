import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_permission.dart';
import 'package:jarwo_terminal_mobile/presentation/main/main_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pairing/pair_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pairing/qr_scanner_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/agent_settings_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/blueprint_list_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/blueprint_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/document_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/flow_diagram_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/interview_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/new_blueprint_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/review_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/tasks_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/session/changes_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/session/permission_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/session/session_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/usage/token_usage_screen.dart';

/// Full-screen routes with typed parameters and the platform's default transitions.
abstract final class AppRoutes {
  static Route<void> pairing() => _page('/pairing', (_) => const PairScreen());

  static Route<String> qrScanner() =>
      _page('/pairing/qr', (_) => const QrScannerScreen());

  static Route<void> session(
    String id, {
    String initialPrompt = '',
    bool sendInitialPrompt = false,
  }) => _page(
    '/sessions/detail',
    (_) => SessionScreen(
      id: id,
      initialPrompt: initialPrompt,
      sendInitialPrompt: sendInitialPrompt,
    ),
  );

  /// Open full-screen Chat above the current page, preserving the source.
  static void openSession(
    BuildContext context,
    String id, {
    String initialPrompt = '',
    bool sendInitialPrompt = false,
  }) {
    final shell = MainScreen.maybeOf(context);
    if (shell != null) {
      shell.openSession(
        id,
        initialPrompt: initialPrompt,
        sendInitialPrompt: sendInitialPrompt,
      );
      return;
    }
    unawaited(
      Navigator.of(context).push<void>(
        session(
          id,
          initialPrompt: initialPrompt,
          sendInitialPrompt: sendInitialPrompt,
        ),
      ),
    );
  }

  static Route<void> permission(AgentPermission p) => _page(
    '/permissions/detail',
    (_) => PermissionScreen(sessionId: p.sessionId, permissionId: p.permissionId),
  );

  static Route<void> changes(
    String sessionId, {
    void Function(String? path, bool proceed)? onDraft,
  }) => _page(
    '/sessions/changes',
    (_) => ChangesScreen(sessionId: sessionId, onDraft: onDraft),
  );

  static Route<void> sessionDiff(WidgetBuilder builder) =>
      _page('/sessions/diff', builder);

  static Route<void> designPreview(WidgetBuilder builder) =>
      _page('/sessions/design', builder, fullscreenDialog: true);

  static Route<void> usage(TerminalCubit client) =>
      _page('/usage', (_) => TokenUsageScreen(client));

  static Route<void> blueprints() =>
      _page('/pipeline', (_) => const BlueprintListScreen());

  static Route<void> newBlueprint() =>
      _page('/pipeline/new', (_) => const NewBlueprintScreen());

  static void openBlueprint(BuildContext context, String name) {
    unawaited(context.read<PipelineCubit>().open(name));
    unawaited(
      Navigator.of(context).push<void>(
        _page('/pipeline/blueprint', (_) => BlueprintScreen(name: name)),
      ),
    );
  }

  static Route<void> agentSettings(String name) =>
      _page('/pipeline/agents', (_) => AgentSettingsScreen(name: name));

  static Route<void> interview(String name) =>
      _page('/pipeline/interview', (_) => InterviewScreen(name: name));

  static Route<void> review(String name, String stage) =>
      _page('/pipeline/review', (_) => ReviewScreen(name: name, stage: stage));

  static Route<void> tasks(String name) =>
      _page('/pipeline/tasks', (_) => TasksScreen(name: name));

  static Route<void> document(BuildContext origin, String name, String file) =>
      _page('/pipeline/document', (_) {
        final pipeline = origin.read<PipelineCubit>();
        return DocumentScreen(
          api: pipeline.api,
          root: pipeline.state.root,
          name: name,
          file: file,
        );
      });

  static Route<void> flowDiagram(String name, String diagram) => _page(
    '/pipeline/diagram',
    (_) => FlowDiagramScreen(blueprint: name, diagram: diagram),
  );

  static Route<void> pipelinePreview(WidgetBuilder builder) =>
      _page('/pipeline/preview', builder);

  static MaterialPageRoute<T> _page<T>(
    String name,
    WidgetBuilder builder, {
    bool fullscreenDialog = false,
  }) => MaterialPageRoute<T>(
    settings: RouteSettings(name: name),
    builder: builder,
    fullscreenDialog: fullscreenDialog,
  );
}
