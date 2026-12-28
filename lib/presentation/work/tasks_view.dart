import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_state.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_state.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/main_header.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/workspace_sheet.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/add_task_sheet.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/run_orchestrator_sheet.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/task_state.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_switch.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// The tasks of one blueprint: how far it is, what runs, what is next.
class TasksView extends StatefulWidget {
  const TasksView({super.key});

  @override
  State<TasksView> createState() => _TasksViewState();
}

class _TasksViewState extends State<TasksView> {
  bool _showDone = false;

  /// The blueprint picked here. Another page may open a different one; when
  /// it closes, this tab opens its own again.
  String _chosen = '';

  @override
  void initState() {
    super.initState();
    _follow(context.read<PipelineCubit>().state);
  }

  void _follow(PipelineState state) {
    if (state.openName.isNotEmpty || state.blueprints.isEmpty) return;
    final names = state.blueprints.map((b) => b.name);
    // Work in progress first, then any blueprint that has tasks.
    final name = names.contains(_chosen)
        ? _chosen
        : (state.blueprints
                      .where((b) => b.cardsActive > 0 || b.cardsBlocked > 0)
                      .firstOrNull ??
                  state.blueprints.where((b) => b.cardsTotal > 0).firstOrNull ??
                  state.blueprints.first)
              .name;
    // Opening emits a new state: never during a build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final cubit = context.read<PipelineCubit>();
      if (cubit.state.openName.isEmpty) unawaited(cubit.open(name));
    });
  }

  Future<void> _pick(PipelineState state) async {
    final pipeline = context.read<PipelineCubit>();
    final router = context.router;
    final workspaces = context.read<TerminalCubit>().state.workspaces.length;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .75,
      ),
      builder: (sheet) {
        void choose(VoidCallback then) {
          Navigator.of(sheet).pop();
          then();
        }

        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final b in state.blueprints)
                ListTile(
                  title: Text(b.name),
                  subtitle: Text(
                    context.uiText(
                      '${b.cardsDone} dari ${b.cardsTotal} selesai',
                      '${b.cardsDone} of ${b.cardsTotal} done',
                    ),
                  ),
                  trailing: b.name == state.openName
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => choose(() {
                    _chosen = b.name;
                    unawaited(pipeline.open(b.name));
                  }),
                ),
              ListTile(
                leading: const Icon(Icons.account_tree_outlined),
                title: Text(
                  context.uiText('Semua blueprint', 'All blueprints'),
                ),
                onTap: () => choose(
                  () =>
                      unawaited(router.push<void>(const BlueprintListRoute())),
                ),
              ),
              if (workspaces > 1) ...[
                const Divider(),
                ...workspaceRows(
                  context,
                  (path) => choose(() => pipeline.selectRoot(path)),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) =>
      BlocConsumer<PipelineCubit, PipelineState>(
        listenWhen: (a, b) =>
            a.openName != b.openName || a.blueprints != b.blueprints,
        listener: (context, state) => _follow(state),
        builder: (context, state) {
          final terminal = context.watch<TerminalCubit>().state;
          final name = state.openName;
          final p = state.snapshot;
          final online = state.canAct(PipelineCaps.control);
          final choice =
              state.blueprints.isNotEmpty || terminal.workspaces.length > 1;
          return Scaffold(
            appBar: shellAppBar(
              context,
              title: context.uiText('Pekerjaan', 'Work'),
              subtitle: name.isEmpty
                  ? connectionText(context, terminal)
                  : '$name / ${connectionText(context, terminal)}',
              onTitle: choice ? () => unawaited(_pick(state)) : null,
              titleTooltip: context.uiText(
                'Pilih proyek atau blueprint',
                'Choose a project or blueprint',
              ),
              bottom: workSwitch(context, WorkView.tasks),
              actions: [
                if (p != null && online && p.cards.length < maxCards)
                  IconButton(
                    tooltip: context.uiText('Tambah tugas', 'Add task'),
                    icon: const Icon(Icons.add),
                    onPressed: () =>
                        unawaited(showAddTask(context, name: name, p: p)),
                  ),
              ],
            ),
            body: RefreshIndicator(
              onRefresh: () async {
                final cubit = context.read<PipelineCubit>();
                await cubit.loadList();
                await cubit.refreshOpen();
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  if (name.isNotEmpty) PipelineNotices(blueprint: name),
                  if (!state.can(PipelineCaps.read))
                    EmptyMessage(
                      terminal.connected
                          ? context.uiText(
                              'PC ini belum mendukung Pipeline.',
                              'This PC does not support Pipeline yet.',
                            )
                          : context.uiText(
                              'Tugas muncul setelah PC tersambung.',
                              'Tasks appear once your PC is connected.',
                            ),
                      icon: Icons.checklist,
                    )
                  else if (state.blueprints.isEmpty && !state.listLoading)
                    EmptyMessage(
                      context.uiText(
                        'Belum ada blueprint di workspace ini.',
                        'No blueprints in this workspace yet.',
                      ),
                      icon: Icons.account_tree_outlined,
                    )
                  else if (p == null)
                    const Padding(
                      padding: EdgeInsets.all(48),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (p.cards.isEmpty)
                    EmptyMessage(
                      context.uiText(
                        'Belum ada tugas. Jalankan Issue Generator dulu.',
                        'No tasks yet. Run the Issue Generator first.',
                      ),
                      icon: Icons.view_kanban_outlined,
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: _tasks(context, name, p, terminal),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      );

  List<Widget> _tasks(
    BuildContext context,
    String name,
    PipelineSnapshot p,
    TerminalState terminal,
  ) {
    final l = context.interfaceLanguage;
    final states = {
      for (final c in p.cards) c.id: taskState(l, p, c, terminal),
    };
    final now =
        p.cards
            .where((c) => c.status != 'backlog' && c.status != 'selesai')
            .toList()
          ..sort((a, b) {
            final r = states[a.id]!.rank.compareTo(states[b.id]!.rank);
            return r != 0 ? r : b.updated.compareTo(a.updated);
          });
    int waits(PipelineCard c) => p.ready.contains(c.id) ? 0 : 1;
    final next = p.cards.where((c) => c.status == 'backlog').toList()
      ..sort((a, b) {
        final r = waits(a).compareTo(waits(b));
        return r != 0 ? r : a.priority.compareTo(b.priority);
      });
    final done = p.cards.where((c) => c.status == 'selesai').toList()
      ..sort((a, b) => b.updated.compareTo(a.updated));
    Widget row(PipelineCard c) => _TaskRow(
      card: c,
      state: states[c.id]!,
      onTap: () =>
          unawaited(context.router.push<void>(TaskRoute(name: name, id: c.id))),
    );
    return [
      _Summary(name: name, p: p),
      if (now.isNotEmpty) ...[
        SectionTitle(l.text('Dikerjakan', 'In progress'), count: now.length),
        ...now.map(row),
      ],
      if (next.isNotEmpty) ...[
        SectionTitle(l.text('Berikutnya', 'Up next'), count: next.length),
        ...next.map(row),
      ],
      if (done.isNotEmpty) ...[
        const Divider(height: 20),
        PlainRow(
          leading: Icon(
            Icons.check_circle_outline,
            size: 22,
            color: AppColors.ink(context, AppColors.done),
          ),
          title: l.text('Selesai', 'Done'),
          trailing: Row(
            children: [
              Text('${done.length}', style: rowDetail(context)),
              const SizedBox(width: 6),
              Icon(
                _showDone ? Icons.expand_less : Icons.expand_more,
                size: 22,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ],
          ),
          onTap: () => setState(() => _showDone = !_showDone),
        ),
        if (_showDone) ...done.map(row),
      ],
    ];
  }
}

/// How far the blueprint is, and whether agents take more tasks.
class _Summary extends StatelessWidget {
  const _Summary({required this.name, required this.p});
  final String name;
  final PipelineSnapshot p;

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    final done = p.count('selesai'), all = p.cards.length;
    return BoxCard(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 14, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l.text('$done dari $all selesai', '$done of $all done'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(_who(l, done == all), style: rowDetail(context)),
                    ],
                  ),
                ),
                if (p.orchestrator.running || done < all) ...[
                  const SizedBox(width: 10),
                  _button(context),
                ],
              ],
            ),
            const SizedBox(height: 14),
            ThinProgress(done / all, color: AppColors.done),
          ],
        ),
      ),
    );
  }

  String _who(InterfaceLanguage l, bool finished) {
    final working = p.cards.where(atWork).length;
    if (working > 0) {
      return l.text(
        '$working agen sedang bekerja',
        working == 1 ? '1 agent at work' : '$working agents at work',
      );
    }
    if (p.orchestrator.running) {
      return l.text(
        'Menunggu tugas yang siap',
        'Waiting for a task that is ready',
      );
    }
    return finished
        ? l.text('Semua tugas beres', 'Every task is done')
        : l.text('Tidak ada agen yang bekerja', 'No agent is working');
  }

  Widget _button(BuildContext context) {
    final l = context.interfaceLanguage;
    final state = context.watch<PipelineCubit>().state;
    final busy = state.busy.contains('orchestrate');
    final online = state.canAct(PipelineCaps.control) && !busy;
    final style = FilledButton.styleFrom(
      minimumSize: const Size(0, 44),
      padding: const EdgeInsets.symmetric(horizontal: 14),
    );
    return p.orchestrator.running
        ? FilledButton.tonalIcon(
            style: style,
            onPressed: online ? () => unawaited(_pause(context)) : null,
            icon: const Icon(Icons.pause, size: 20),
            label: BusyLabel(l.text('Jeda', 'Pause'), busy: busy),
          )
        : FilledButton.icon(
            style: style,
            onPressed: online && p.gate('issues').isEmpty
                ? () =>
                      unawaited(showRunOrchestrator(context, name: name, p: p))
                : null,
            icon: const Icon(Icons.play_arrow, size: 20),
            label: BusyLabel(l.text('Jalankan', 'Run'), busy: busy),
          );
  }

  Future<void> _pause(BuildContext context) => runPipelineAction(
    context,
    PipelineCaps.control,
    PipelineAction('pipeline_orchestrate', {
      'name': name,
      'run': false,
    }, key: 'orchestrate'),
    label: context.uiText('Jeda', 'Pause'),
    success: context.uiText(
      'Dijeda. Agen yang sedang bekerja menyelesaikan tugasnya dulu.',
      'Paused. Agents already at work finish their task first.',
    ),
  );
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.card,
    required this.state,
    required this.onTap,
  });
  final PipelineCard card;
  final TaskState state;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final color = state.color == null
        ? muted
        : AppColors.ink(context, state.color!);
    return PlainRow(
      leading: Icon(state.icon, size: 22, color: color),
      title: card.title,
      state: state.text,
      stateColor: color,
      detail: state.detail,
      trailing: Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Icon(Icons.chevron_right, size: 20, color: muted),
      ),
      onTap: onTap,
    );
  }
}
