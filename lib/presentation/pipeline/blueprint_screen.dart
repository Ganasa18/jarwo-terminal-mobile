import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_state.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_steps.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/document_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/blueprint_progress.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/issue_sheet.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/run_agents.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/step_row.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';

/// One blueprint. Until it has tasks: its steps, each with what the owner can
/// do now. After that: whether its agents run, on what, and their log.
@RoutePage()
class BlueprintScreen extends StatefulWidget {
  const BlueprintScreen({super.key, required this.name});
  final String name;

  @override
  State<BlueprintScreen> createState() => _BlueprintScreenState();
}

class _BlueprintScreenState extends State<BlueprintScreen> {
  late final PipelineCubit _cubit = context.read<PipelineCubit>();

  Future<bool> _confirm(
    BuildContext context,
    String title,
    String body,
    String action,
  ) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(context.uiText('Batal', 'Cancel')),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Theme.of(context).colorScheme.onError,
              ),
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  /// Every card goes; the PC refuses while the orchestrator or a card runs.
  Future<void> _clearBoard(BuildContext context) async {
    final label = context.uiText('Kosongkan Kanban', 'Empty the Kanban');
    if (!await _confirm(
      context,
      '$label?',
      context.uiText(
        'Semua tugas di Kanban "${widget.name}" dihapus. Ini tidak bisa dibatalkan dari HP.',
        'Every task on the "${widget.name}" Kanban is removed. This cannot be undone from the phone.',
      ),
      context.uiText('Kosongkan', 'Empty'),
    )) {
      return;
    }
    if (!context.mounted) return;
    await runPipelineAction(
      context,
      PipelineCaps.manage,
      PipelineAction('pipeline_cards_clear', {
        'name': widget.name,
      }, key: 'clear:${widget.name}'),
      label: label,
    );
  }

  /// Moves the blueprint to the PC's archive; the PC refuses while a
  /// review or task runs.
  Future<void> _archive(BuildContext context) async {
    final label = context.uiText('Arsipkan blueprint', 'Archive blueprint');
    if (!await _confirm(
      context,
      '$label?',
      context.uiText(
        'Blueprint "${widget.name}" dipindah ke arsip di PC dan hilang dari daftar. Mengembalikannya hanya bisa dari PC.',
        'Blueprint "${widget.name}" moves to the archive on the PC and leaves the list. It can only be restored from the PC.',
      ),
      context.uiText('Arsipkan', 'Archive'),
    )) {
      return;
    }
    if (!context.mounted) return;
    final ok = await runPipelineAction(
      context,
      PipelineCaps.manage,
      PipelineAction('pipeline_archive', {
        'name': widget.name,
      }, key: 'archive:${widget.name}'),
      label: label,
      success: context.uiText(
        '"${widget.name}" diarsipkan.',
        '"${widget.name}" archived.',
      ),
    );
    if (ok && context.mounted) context.router.pop();
  }

  @override
  void dispose() {
    _cubit.leave(widget.name);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PipelineCubit>().state;
    final p = state.openName == widget.name ? state.snapshot : null;
    final spec = state.openName == widget.name ? state.spec : null;
    final question = state.questionFor(widget.name);
    final steps = pipelineSteps(
      spec == null || question == null ? spec : _withQuestion(spec, question),
      p,
    );
    final focus = focusStep(steps);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.name),
        actions: [
          if (state.can(PipelineCaps.manage))
            PopupMenuButton<String>(
              enabled: p != null && state.canAct(PipelineCaps.manage),
              onSelected: (choice) =>
                  choice == 'clear' ? _clearBoard(context) : _archive(context),
              itemBuilder: (context) => [
                if (p != null && p.cards.isNotEmpty)
                  PopupMenuItem(
                    value: 'clear',
                    child: Text(
                      context.uiText('Kosongkan Kanban', 'Empty the Kanban'),
                    ),
                  ),
                PopupMenuItem(
                  value: 'archive',
                  child: Text(
                    context.uiText('Arsipkan blueprint', 'Archive blueprint'),
                  ),
                ),
              ],
            ),
        ],
      ),
      bottomNavigationBar: p == null
          ? null
          : _bar(context, state, p, spec, focus),
      body: RefreshIndicator(
        onRefresh: _cubit.refreshOpen,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 20),
          children: [
            PipelineNotices(blueprint: widget.name),
            if (p == null && state.openLoading)
              const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (p == null)
              EmptyMessage(
                state.openError ??
                    context.uiText(
                      'Data blueprint belum tersedia.',
                      'Blueprint data is not available yet.',
                    ),
                icon: Icons.account_tree_outlined,
              )
            else ...[
              if (state.openError != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Text(
                    state.openError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              if (p.cards.isEmpty) ...[
                if (spec?.description.isNotEmpty ?? false)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                    child: Text(
                      spec!.description,
                      style: const TextStyle(fontSize: 15, height: 1.4),
                    ),
                  ),
                for (final step in steps)
                  StepRow(
                    step,
                    p: p,
                    spec: spec,
                    onOpen: () => _openStep(context, step, p, spec),
                  ),
              ] else
                BlueprintProgress(
                  root: state.root,
                  p: p,
                  spec: spec,
                  steps: steps,
                  onStep: (step) => _openStep(context, step, p, spec),
                ),
            ],
          ],
        ),
      ),
    );
  }

  /// What the owner does next: a step that waits for them, else the agents.
  Widget? _bar(
    BuildContext context,
    PipelineState state,
    PipelineSnapshot p,
    BlueprintSpec? spec,
    PipelineStep? focus,
  ) {
    if (p.cards.isEmpty) {
      return focus == null
          ? null
          : StickyBar(
              children: [
                FilledButton(
                  onPressed: () => _openStep(context, focus, p, spec),
                  child: Text(_focusLabel(context, focus)),
                ),
              ],
            );
    }
    if (p.count('selesai') == p.cards.length && !p.orchestrator.running) {
      return null;
    }
    final setup = state.setup;
    return StickyBar(
      children: [
        if (setup != null)
          Text(
            setupText(context, setup),
            textAlign: TextAlign.center,
            style: rowDetail(context),
          ),
        RunButton(
          running: p.orchestrator.running,
          on: [(state.root, widget.name)],
        ),
      ],
    );
  }

  /// The list may know of a question before `open` returns it.
  static BlueprintSpec _withQuestion(BlueprintSpec spec, InterviewQuestion q) =>
      spec.question == null ? BlueprintSpec.withQuestion(spec, q) : spec;

  String _focusLabel(BuildContext context, PipelineStep step) =>
      switch (step.key) {
        StepKey.interview => context.uiText(
          'Jawab pertanyaan',
          'Answer the question',
        ),
        StepKey.issues => context.uiText('Buat issue', 'Generate issues'),
        StepKey.tasks => context.uiText('Buka tugas', 'Open tasks'),
        _ =>
          step.state == StepStatus.owner
              ? context.uiText(
                  'Putuskan ${stepTitle(context, step.key).toLowerCase()}',
                  'Decide ${stepTitle(context, step.key).toLowerCase()}',
                )
              : context.uiText(
                  'Mulai ${stepTitle(context, step.key).toLowerCase()}',
                  'Start ${stepTitle(context, step.key).toLowerCase()}',
                ),
      };

  void _openStep(
    BuildContext context,
    PipelineStep step,
    PipelineSnapshot p,
    BlueprintSpec? spec,
  ) {
    PageRouteInfo? route;
    switch (step.key) {
      case StepKey.interview:
        final question = context.read<PipelineCubit>().state.questionFor(
          widget.name,
        );
        if (question != null) {
          route = InterviewRoute(name: widget.name);
        } else if (spec != null && spec.files.isNotEmpty) {
          unawaited(showDocuments(context, widget.name, spec));
          return;
        }
      case StepKey.prd || StepKey.alur || StepKey.ui:
        if (step.state == StepStatus.locked) return;
        route = ReviewRoute(name: widget.name, stage: step.stage);
      case StepKey.issues:
        if (step.state == StepStatus.open) {
          unawaited(showIssueSheet(context, widget.name, p));
          return;
        }
        if (step.state == StepStatus.done) {
          return context.showTasks(widget.name);
        }
      case StepKey.tasks:
        if (step.state != StepStatus.locked) {
          return context.showTasks(widget.name);
        }
    }
    if (route != null) unawaited(context.router.push<void>(route));
  }
}

/// The written documents of a blueprint, each opened as Markdown.
Future<void> showDocuments(
  BuildContext context,
  String name,
  BlueprintSpec spec,
) => showModalBottomSheet<void>(
  context: context,
  builder: (sheet) => SafeArea(
    child: ListView(
      shrinkWrap: true,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text(
            context.uiText('Dokumen blueprint', 'Blueprint documents'),
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
        ),
        for (final f in spec.files)
          ListTile(
            leading: const Icon(Icons.description_outlined),
            title: Text(f.file),
            subtitle: Text(agoText(context, f.modifiedMs)),
            onTap: () {
              Navigator.of(sheet).pop();
              unawaited(openDocument(context, name, f.file));
            },
          ),
      ],
    ),
  ),
);
