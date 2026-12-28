import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_state.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/core/components/label/section_label.dart';
import 'package:jarwo_terminal_mobile/core/components/motion/motion.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_steps.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/document_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/issue_sheet.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// One blueprint from interview to Kanban: six steps, each with what the
/// owner can do now. Mirrors the "Ringkasan v2" mockup.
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
          IconButton(
            tooltip: context.uiText('Pengaturan agen', 'Agent settings'),
            onPressed: p == null
                ? null
                : () => context.router.push<void>(
                    AgentSettingsRoute(name: widget.name),
                  ),
            icon: const Icon(Icons.tune),
          ),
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
      bottomNavigationBar: focus == null || p == null
          ? null
          : StickyBar(
              children: [
                FilledButton(
                  onPressed: () => _openStep(context, focus, p, spec),
                  child: Text(_focusLabel(context, focus)),
                ),
              ],
            ),
      body: RefreshIndicator(
        onRefresh: _cubit.refreshOpen,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 32),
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
              _Header(p: p, spec: spec, state: state),
              if (state.openError != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Text(
                    state.openError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              for (final (i, step) in steps.indexed)
                Appear(
                  order: i,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                    child: Opacity(
                      opacity: state.online || state.demo ? 1 : .7,
                      child: _StepCard(
                        number: i + 1,
                        step: step,
                        p: p,
                        spec: spec,
                        focus: step == focus,
                        onOpen: () => _openStep(context, step, p, spec),
                      ),
                    ),
                  ),
                ),
              if (p.orchestrator.log.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: SectionLabel(
                    context.uiText('LOG PIPELINE', 'PIPELINE LOG'),
                  ),
                ),
                for (final line in p.orchestrator.log.reversed.take(6))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
                    child: Text(line, style: const TextStyle(fontSize: 12.5)),
                  ),
              ],
            ],
          ],
        ),
      ),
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

class _Header extends StatelessWidget {
  const _Header({required this.p, required this.spec, required this.state});
  final PipelineSnapshot p;
  final BlueprintSpec? spec;
  final PipelineState state;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final done = p.count('selesai');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (spec?.description.isNotEmpty ?? false)
            Text(spec!.description, style: const TextStyle(fontSize: 14)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (p.platform.isNotEmpty) Pill(p.platform, AppColors.accent),
              if (p.cards.isNotEmpty)
                Pill(
                  context.uiText(
                    '$done/${p.cards.length} tugas',
                    '$done/${p.cards.length} tasks',
                  ),
                  AppColors.done,
                ),
              if (p.orchestrator.running)
                Pill('Orchestrator', AppColors.busy, icon: Icons.play_arrow),
            ],
          ),
          if (state.openSyncedMs > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                state.online
                    ? context.uiText(
                        'Disinkronkan ${agoText(context, state.openSyncedMs)}',
                        'Synced ${agoText(context, state.openSyncedMs)}',
                      )
                    : context.uiText(
                        'Data terakhir ${agoText(context, state.openSyncedMs)} · mungkin sudah berubah',
                        'Last data ${agoText(context, state.openSyncedMs)} · may have changed',
                      ),
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.number,
    required this.step,
    required this.p,
    required this.spec,
    required this.focus,
    required this.onOpen,
  });
  final int number;
  final PipelineStep step;
  final PipelineSnapshot p;
  final BlueprintSpec? spec;
  final bool focus;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final locked = step.state == StepStatus.locked;
    final (status, detail) = _describe(context);
    return Panel(
      accent: focus && step.state == StepStatus.owner ? AppColors.ask : null,
      onTap: locked ? null : onOpen,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StepBadge(number, step.state),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stepTitle(context, step.key),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: locked ? scheme.onSurfaceVariant : null,
                  ),
                ),
                // Below the title: a long status never squeezes it.
                const SizedBox(height: 6),
                Pill(status, stepColor(context, step.state)),
                if (detail.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    detail,
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (!locked) ...[
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
          ],
        ],
      ),
    );
  }

  (String, String) _describe(BuildContext context) {
    final state = step.state;
    if (state == StepStatus.locked) {
      return (
        context.uiText('Terkunci', 'Locked'),
        step.reason.isEmpty
            ? context.uiText(
                'Menunggu tahap sebelumnya.',
                'Waits for the step before.',
              )
            : step.reason,
      );
    }
    switch (step.key) {
      case StepKey.interview:
        final s = spec;
        final q = s?.question;
        return switch (state) {
          StepStatus.owner => (
            context.uiText('Menunggu jawaban', 'Needs your answer'),
            q == null
                ? ''
                : '${q.order > 0 ? context.uiText('Pertanyaan ${q.order}${q.total > 0 ? ' dari ${q.total}' : ''}: ', 'Question ${q.order}${q.total > 0 ? ' of ${q.total}' : ''}: ') : ''}${q.question}',
          ),
          StepStatus.done => (
            context.uiText('Selesai', 'Done'),
            context.uiText(
              '${s?.answers.length ?? 0} jawaban · ${s?.files.length ?? 0} dokumen',
              '${s?.answers.length ?? 0} answers · ${s?.files.length ?? 0} documents',
            ),
          ),
          _ => (
            context.uiText('Agen menulis', 'Agent writing'),
            context.uiText(
              'Agen menganalisis dan menulis dokumen.',
              'The agent is analysing and writing.',
            ),
          ),
        };
      case StepKey.prd || StepKey.alur || StepKey.ui:
        final r = p.review(step.stage);
        final votes = r.ai
            ? context.uiText(
                '${r.aiVotes.length}/${r.reviewers.length} suara AI',
                '${r.aiVotes.length}/${r.reviewers.length} AI votes',
              )
            : '';
        final round = r.round > 0
            ? context.uiText('putaran ${r.round}', 'round ${r.round}')
            : '';
        final extra = switch (r.status) {
          'revisi' ||
          'ditolak' when r.revisionSentTo.isNotEmpty => context.uiText(
            'Revisi dikirim ke agen',
            'Revision sent to an agent',
          ),
          'revisi' || 'ditolak' => context.uiText(
            'Kirim catatan revisi ke agen',
            'Send revision notes to an agent',
          ),
          'seri' => context.uiText(
            'Suara seri: keputusanmu menentukan',
            'Tied vote: your decision settles it',
          ),
          _ => '',
        };
        return (
          reviewStatusLabel(context, r.status),
          [votes, round, extra].where((s) => s.isNotEmpty).join(' · '),
        );
      case StepKey.issues:
        return switch (state) {
          StepStatus.done => (
            context.uiText('Selesai', 'Done'),
            context.uiText(
              '${p.cards.length} issue di Kanban',
              '${p.cards.length} issues on the board',
            ),
          ),
          StepStatus.working => (
            context.uiText('Berjalan', 'Running'),
            context.uiText(
              'Agen menulis issue.',
              'An agent is writing issues.',
            ),
          ),
          _ => (
            context.uiText('Siap', 'Ready'),
            context.uiText(
              'Gerbang terbuka: buat issue dari dokumen.',
              'Gate open: generate issues from the documents.',
            ),
          ),
        };
      case StepKey.tasks:
        final parts = [
          for (final s in cardStatuses)
            if (p.count(s) > 0)
              '${p.count(s)} ${cardStatusLabel(context, s).toLowerCase()}',
        ];
        return (
          switch (state) {
            StepStatus.done => context.uiText('Selesai', 'Done'),
            StepStatus.working => context.uiText('Berjalan', 'Running'),
            StepStatus.owner => context.uiText('Perlu dicek', 'Needs a look'),
            _ => context.uiText('Siap', 'Ready'),
          },
          parts.join(' · '),
        );
    }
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
