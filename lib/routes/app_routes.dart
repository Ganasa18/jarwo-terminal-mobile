import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../modules/home/views/shell_page.dart';
import '../modules/pairing/views/pair_page.dart';
import '../modules/pairing/views/qr_scanner_page.dart';
import '../modules/pipeline/controllers/pipeline_cubit.dart';
import '../modules/pipeline/views/agent_settings_page.dart';
import '../modules/pipeline/views/blueprint_list.dart';
import '../modules/pipeline/views/blueprint_page.dart';
import '../modules/pipeline/views/document_page.dart';
import '../modules/pipeline/views/flow_diagram_page.dart';
import '../modules/pipeline/views/interview_page.dart';
import '../modules/pipeline/views/new_blueprint_page.dart';
import '../modules/pipeline/views/review_page.dart';
import '../modules/pipeline/views/tasks_page.dart';
import '../modules/sessions/controllers/terminal_cubit.dart';
import '../modules/sessions/views/changes_page.dart';
import '../modules/sessions/views/permission_page.dart';
import '../modules/sessions/views/session_page.dart';
import '../modules/usage/views/token_usage.dart';

/// Full-screen routes with typed parameters and the platform's default transitions.
abstract final class AppRoutes {
  static Route<void> pairing() => _page('/pairing', (_) => const PairPage());

  static Route<String> qrScanner() =>
      _page('/pairing/qr', (_) => const QrScannerPage());

  static Route<void> session(
    String id, {
    String initialPrompt = '',
    bool sendInitialPrompt = false,
  }) => _page(
    '/sessions/detail',
    (_) => SessionPage(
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
    final shell = ShellPage.maybeOf(context);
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
    (_) => PermissionPage(sessionId: p.sessionId, permissionId: p.permissionId),
  );

  static Route<void> changes(
    String sessionId, {
    void Function(String? path, bool proceed)? onDraft,
  }) => _page(
    '/sessions/changes',
    (_) => ChangesPage(sessionId: sessionId, onDraft: onDraft),
  );

  static Route<void> sessionDiff(WidgetBuilder builder) =>
      _page('/sessions/diff', builder);

  static Route<void> designPreview(WidgetBuilder builder) =>
      _page('/sessions/design', builder, fullscreenDialog: true);

  static Route<void> usage(TerminalCubit client) =>
      _page('/usage', (_) => TokenUsagePage(client));

  static Route<void> blueprints() =>
      _page('/pipeline', (_) => const BlueprintListPage());

  static Route<void> newBlueprint() =>
      _page('/pipeline/new', (_) => const NewBlueprintPage());

  static void openBlueprint(BuildContext context, String name) {
    unawaited(context.read<PipelineCubit>().open(name));
    unawaited(
      Navigator.of(context).push<void>(
        _page('/pipeline/blueprint', (_) => BlueprintPage(name: name)),
      ),
    );
  }

  static Route<void> agentSettings(String name) =>
      _page('/pipeline/agents', (_) => AgentSettingsPage(name: name));

  static Route<void> interview(String name) =>
      _page('/pipeline/interview', (_) => InterviewPage(name: name));

  static Route<void> review(String name, String stage) =>
      _page('/pipeline/review', (_) => ReviewPage(name: name, stage: stage));

  static Route<void> tasks(String name) =>
      _page('/pipeline/tasks', (_) => TasksPage(name: name));

  static Route<void> document(BuildContext origin, String name, String file) =>
      _page('/pipeline/document', (_) {
        final pipeline = origin.read<PipelineCubit>();
        return DocumentPage(
          api: pipeline.api,
          root: pipeline.state.root,
          name: name,
          file: file,
        );
      });

  static Route<void> flowDiagram(String name, String diagram) => _page(
    '/pipeline/diagram',
    (_) => FlowDiagramPage(blueprint: name, diagram: diagram),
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
