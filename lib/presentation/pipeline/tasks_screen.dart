import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/badge/agent_badge.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/core/components/status/status_dot.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/add_task_sheet.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/run_orchestrator_sheet.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/task_sheets.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// The Kanban as a list: the orchestrator on top, cards by status.
@RoutePage()
class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key, required this.name});
  final String name;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  String _status = '';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PipelineCubit>().state;
    final p = state.openName == widget.name ? state.snapshot : null;
    final online = state.canAct(PipelineCaps.control);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          context.uiText('Tugas · ${widget.name}', 'Tasks · ${widget.name}'),
        ),
      ),
      floatingActionButton: p == null || !online || p.cards.length >= maxCards
          ? null
          : FloatingActionButton.extended(
              onPressed: () =>
                  unawaited(showAddTask(context, name: widget.name, p: p)),
              icon: const Icon(Icons.add),
              label: Text(context.uiText('Tambah tugas', 'Add task')),
            ),
      body: RefreshIndicator(
        onRefresh: context.read<PipelineCubit>().refreshOpen,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            PipelineNotices(blueprint: widget.name),
            if (p == null)
              const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: _OrchestratorCard(
                  name: widget.name,
                  p: p,
                  online: online,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final s in ['', ...cardStatuses])
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(
                              s.isEmpty
                                  ? context.uiText(
                                      'Semua ${p.cards.length}',
                                      'All ${p.cards.length}',
                                    )
                                  : '${cardStatusLabel(context, s)} ${p.count(s)}',
                            ),
                            selected: _status == s,
                            showCheckmark: false,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) => setState(() => _status = s),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (p.cards.isEmpty)
                EmptyMessage(
                  context.uiText(
                    'Belum ada tugas. Jalankan Issue Generator dulu.',
                    'No tasks yet. Run the Issue Generator first.',
                  ),
                  icon: Icons.view_kanban_outlined,
                ),
              for (final c in _sorted(p))
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: TaskTile(
                    card: c,
                    ready: p.ready.contains(c.id),
                    onTap: () => unawaited(
                      showTaskDetail(context, name: widget.name, id: c.id),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  /// What needs the owner first: blocked, review, working, then backlog.
  List<PipelineCard> _sorted(PipelineSnapshot p) {
    const order = ['terblokir', 'review', 'dikerjakan', 'backlog', 'selesai'];
    return p.cards.where((c) => _status.isEmpty || c.status == _status).toList()
      ..sort((a, b) {
        final s = order.indexOf(a.status).compareTo(order.indexOf(b.status));
        return s != 0 ? s : a.priority.compareTo(b.priority);
      });
  }
}

class _OrchestratorCard extends StatelessWidget {
  const _OrchestratorCard({
    required this.name,
    required this.p,
    required this.online,
  });
  final String name;
  final PipelineSnapshot p;
  final bool online;

  @override
  Widget build(BuildContext context) {
    final o = p.orchestrator;
    final terminal = context.watch<TerminalCubit>().state;
    final busy = context.watch<PipelineCubit>().state.busy.contains(
      'orchestrate',
    );
    final scheme = Theme.of(context).colorScheme;
    final active = p.count('dikerjakan');
    return Panel(
      accent: o.running ? AppColors.busy : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                o.running
                    ? Icons.play_circle_outline
                    : Icons.pause_circle_outline,
                color: o.running ? AppColors.busy : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  o.running
                      ? context.uiText(
                          'Orchestrator berjalan',
                          'Orchestrator running',
                        )
                      : context.uiText(
                          'Orchestrator berhenti',
                          'Orchestrator stopped',
                        ),
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
              if (o.running && o.agent.isNotEmpty)
                AgentBadge(
                  profile: terminal.agent(o.agent),
                  id: o.agent,
                  size: 22,
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            [
              if (o.running)
                context.uiText(
                  '${o.parallel} paralel',
                  '${o.parallel} parallel',
                ),
              context.uiText('$active dikerjakan', '$active in progress'),
              context.uiText(
                '${p.ready.length} siap',
                '${p.ready.length} ready',
              ),
            ].join(' · '),
            style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
          ),
          if (o.log.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              o.log.last,
              style: const TextStyle(fontSize: 12.5),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
          const SizedBox(height: 12),
          if (o.running)
            OutlinedButton(
              onPressed: online && !busy
                  ? () => unawaited(_stop(context))
                  : null,
              child: BusyLabel(
                context.uiText('Hentikan penjadwalan', 'Stop scheduling'),
                busy: busy,
              ),
            )
          else
            FilledButton(
              onPressed:
                  online &&
                      !busy &&
                      p.cards.isNotEmpty &&
                      p.gate('issues').isEmpty
                  ? () => unawaited(
                      showRunOrchestrator(context, name: name, p: p),
                    )
                  : null,
              child: Text(
                context.uiText('Jalankan orchestrator', 'Run orchestrator'),
              ),
            ),
          if (o.running)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                context.uiText(
                  'Menghentikan hanya menjeda penjadwalan; sesi yang sedang bekerja tetap selesai.',
                  'Stopping only pauses scheduling; running sessions still finish.',
                ),
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _stop(BuildContext context) => runPipelineAction(
    context,
    PipelineCaps.control,
    PipelineAction('pipeline_orchestrate', {
      'name': name,
      'run': false,
    }, key: 'orchestrate'),
    label: context.uiText('Hentikan orchestrator', 'Stop orchestrator'),
    success: context.uiText('Penjadwalan dihentikan.', 'Scheduling stopped.'),
  );
}

class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.card,
    required this.ready,
    required this.onTap,
  });
  final PipelineCard card;
  final bool ready;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = card;
    final scheme = Theme.of(context).colorScheme;
    final terminal = context.watch<TerminalCubit>().state;
    final session = c.session.isEmpty ? null : terminal.session(c.session);
    return Panel(
      accent: c.status == 'terblokir' ? scheme.error : null,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                c.id,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 8),
              Pill(
                c.priority,
                c.priority == 'P0' || c.priority == 'P1'
                    ? AppColors.working
                    : AppColors.accent,
              ),
              const Spacer(),
              if (c.locked)
                Pill(
                  context.uiText('Dikerjakan agen', 'Agent working'),
                  AppColors.busy,
                  icon: Icons.lock_outline,
                )
              else if (c.status == 'backlog' && ready)
                Pill(
                  context.uiText('Backlog · siap', 'Backlog · ready'),
                  AppColors.done,
                )
              else
                Pill(
                  cardStatusLabel(context, c.status),
                  cardColor(context, c.status),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            c.title,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
          ),
          if (c.status == 'terblokir' && c.notes.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              c.notes.last,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, color: scheme.error),
            ),
          ] else if (c.deps.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              context.uiText(
                'Bergantung pada ${c.deps.join(', ')}',
                'Depends on ${c.deps.join(', ')}',
              ),
              style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
            ),
          ],
          if (session != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                StatusDot(session.status),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    session.detail.isEmpty
                        ? terminal.sessionTitle(
                            session,
                            english: context.english,
                          )
                        : session.detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => context.openSession(session.id),
                  child: Text(context.uiText('Buka sesi', 'Open session')),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
