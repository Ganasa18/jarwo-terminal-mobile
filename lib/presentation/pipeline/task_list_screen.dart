import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_state.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/main_header.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/add_task_sheet.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/task_sheets.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';

/// Status filters, as the PC names card states.
const _filters = ['', 'dikerjakan', 'review', 'qa', 'terblokir', 'selesai'];

/// The Kanban of one blueprint as a vertical list, filtered by status.
@RoutePage()
class TaskListScreen extends StatefulWidget {
  const TaskListScreen({super.key});

  @override
  State<TaskListScreen> createState() => _TaskListScreenState();
}

class _TaskListScreenState extends State<TaskListScreen> {
  String _status = '';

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
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            for (final b in state.blueprints)
              ListTile(
                title: Text(b.name),
                subtitle: Text(
                  context.uiText(
                    '${b.cardsDone}/${b.cardsTotal} selesai',
                    '${b.cardsDone}/${b.cardsTotal} done',
                  ),
                ),
                trailing: b.name == state.openName
                    ? const Icon(Icons.check)
                    : null,
                onTap: () => Navigator.of(sheet).pop(b.name),
              ),
            ListTile(
              leading: const Icon(Icons.account_tree_outlined),
              title: Text(context.uiText('Semua blueprint', 'All blueprints')),
              onTap: () => Navigator.of(sheet).pop(''),
            ),
          ],
        ),
      ),
    );
    if (picked == null || !mounted) return;
    if (picked.isEmpty) {
      unawaited(context.router.push<void>(const BlueprintListRoute()));
      return;
    }
    _chosen = picked;
    unawaited(context.read<PipelineCubit>().open(picked));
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
          return Scaffold(
            appBar: shellAppBar(
              context,
              title: context.uiText('Tugas', 'Tasks'),
              subtitle: name.isEmpty
                  ? connectionText(context, terminal)
                  : '$name / ${connectionText(context, terminal)}',
              onTitle: state.blueprints.isEmpty
                  ? null
                  : () => unawaited(_pick(state)),
              titleTooltip: context.uiText(
                'Pilih blueprint',
                'Choose blueprint',
              ),
              actions: [
                if (name.isNotEmpty)
                  IconButton(
                    tooltip: context.uiText(
                      'Orchestrator dan papan lengkap',
                      'Orchestrator and full board',
                    ),
                    icon: const Icon(Icons.view_kanban_outlined),
                    onPressed: () => unawaited(
                      context.router.push<void>(TasksRoute(name: name)),
                    ),
                  ),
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
                  else ...[
                    _FilterBar(
                      p: p,
                      selected: _status,
                      onSelected: (s) => setState(() => _status = s),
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
                      _TaskRow(
                        card: c,
                        terminal: terminal,
                        onTap: () => unawaited(
                          showTaskDetail(context, name: name, id: c.id),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          );
        },
      );

  /// What needs the owner first: blocked, review, working, then backlog.
  List<PipelineCard> _sorted(PipelineSnapshot p) {
    const order = [
      'terblokir',
      'qa',
      'review',
      'dikerjakan',
      'backlog',
      'selesai',
    ];
    return p.cards.where((c) => _status.isEmpty || c.status == _status).toList()
      ..sort((a, b) {
        final s = order.indexOf(a.status).compareTo(order.indexOf(b.status));
        if (s != 0) return s;
        final u = b.updated.compareTo(a.updated);
        return u != 0 ? u : a.priority.compareTo(b.priority);
      });
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.p,
    required this.selected,
    required this.onSelected,
  });
  final PipelineSnapshot p;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    child: Row(
      children: [
        for (final s in _filters)
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              label: Text(
                s.isEmpty
                    ? context.uiText('Semua', 'All')
                    : '${cardStatusLabel(context, s)} ${p.count(s)}',
              ),
              selected: selected == s,
              showCheckmark: false,
              onSelected: (_) => onSelected(s),
            ),
          ),
      ],
    ),
  );
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.card,
    required this.terminal,
    required this.onTap,
  });
  final PipelineCard card;
  final TerminalState terminal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = card;
    final scheme = Theme.of(context).colorScheme;
    final color = cardColor(context, c.status);
    final session = c.session.isEmpty ? null : terminal.session(c.session);
    final agent = session == null
        ? ''
        : terminal.agent(session.agent)?.name ?? session.agent;
    final detail = session != null && session.detail.isNotEmpty
        ? session.detail
        : c.notes.isNotEmpty
        ? c.notes.last
        : c.deps.isNotEmpty
        ? context.uiText(
            'Bergantung pada ${c.deps.join(', ')}',
            'Depends on ${c.deps.join(', ')}',
          )
        : '';
    final icon = switch (c.status) {
      'dikerjakan' => Icons.autorenew,
      'review' => Icons.visibility_outlined,
      'qa' => Icons.science_outlined,
      'terblokir' => Icons.pause_circle_outline,
      'selesai' => Icons.check_circle_outline,
      _ => Icons.radio_button_unchecked,
    };
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    cardStatusLabel(context, c.status),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    c.id,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  agoText(context, c.updated),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              c.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            ),
            if (agent.isNotEmpty || detail.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                [agent, detail].where((v) => v.isNotEmpty).join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  color: c.status == 'terblokir'
                      ? scheme.error
                      : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
