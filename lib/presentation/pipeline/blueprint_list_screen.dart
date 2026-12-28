import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_state.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/core/components/motion/motion.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

enum _Filter { all, owner, active, done }

/// The Pipeline tab: the blueprints of one workspace on the PC.
@RoutePage()
class BlueprintListScreen extends StatefulWidget {
  const BlueprintListScreen({super.key});

  @override
  State<BlueprintListScreen> createState() => _BlueprintListScreenState();
}

class _BlueprintListScreenState extends State<BlueprintListScreen> {
  _Filter _filter = _Filter.all;

  bool _shows(BlueprintSummary b) => switch (_filter) {
    _Filter.all => true,
    _Filter.owner => b.needsOwner,
    _Filter.active => b.active,
    _Filter.done => b.finished,
  };

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PipelineCubit>().state;
    final terminal = context.watch<TerminalCubit>().state;
    final cubit = context.read<PipelineCubit>();
    final rows = state.blueprints.where(_shows).toList()
      ..sort((a, b) {
        if (a.needsOwner != b.needsOwner) return a.needsOwner ? -1 : 1;
        return b.updatedMs.compareTo(a.updatedMs);
      });
    final owner = state.blueprints.where((b) => b.needsOwner).length;
    final active = state.blueprints.where((b) => b.active).length;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: const Text('Pipeline', style: TextStyle(fontSize: 20)),
      ),
      floatingActionButton: state.canAct(PipelineCaps.interview)
          ? FloatingActionButton.extended(
              onPressed: () =>
                  context.router.push<void>(const NewBlueprintRoute()),
              icon: const Icon(Icons.add),
              label: Text(context.uiText('Blueprint baru', 'New blueprint')),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: () async {
          if (state.online) {
            await cubit.loadList();
          } else {
            await context.read<TerminalCubit>().retryNow();
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 96),
          children: [
            const PipelineNotices(),
            if (terminal.workspaces.length > 1 || state.demo)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: _WorkspacePicker(state: state, terminal: terminal),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Wrap(
                spacing: 6,
                children: [
                  for (final (filter, label) in [
                    (_Filter.all, context.uiText('Semua', 'All')),
                    (
                      _Filter.owner,
                      context.uiText(
                        'Perlu keputusan $owner',
                        'Needs you $owner',
                      ),
                    ),
                    (
                      _Filter.active,
                      context.uiText('Berjalan $active', 'Active $active'),
                    ),
                    (_Filter.done, context.uiText('Selesai', 'Done')),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: _filter == filter,
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => setState(() => _filter = filter),
                    ),
                ],
              ),
            ),
            if (state.listLoading && state.blueprints.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.listError != null && state.blueprints.isEmpty)
              EmptyMessage(state.listError!, icon: Icons.error_outline)
            else if (rows.isEmpty)
              EmptyMessage(
                state.blueprints.isEmpty
                    ? context.uiText(
                        'Belum ada blueprint di workspace ini.',
                        'No blueprint in this workspace yet.',
                      )
                    : context.uiText(
                        'Tidak ada blueprint untuk filter ini.',
                        'No blueprint matches this filter.',
                      ),
                icon: Icons.account_tree_outlined,
              ),
            for (final (i, b) in rows.indexed)
              Appear(
                key: ValueKey(b.name),
                order: i,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: BlueprintTile(b),
                ),
              ),
            if (state.listSyncedMs > 0)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  context.uiText(
                    'Diperbarui ${agoText(context, state.listSyncedMs)}',
                    'Updated ${agoText(context, state.listSyncedMs)}',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _WorkspacePicker extends StatelessWidget {
  const _WorkspacePicker({required this.state, required this.terminal});
  final PipelineState state;
  final TerminalState terminal;

  @override
  Widget build(BuildContext context) {
    final workspaces = terminal.workspaces;
    final current = workspaces.where((w) => w.path == state.root).firstOrNull;
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      onTap: workspaces.length < 2
          ? null
          : () => showModalBottomSheet<void>(
              context: context,
              builder: (sheet) => SafeArea(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final w in workspaces)
                      ListTile(
                        leading: const Icon(Icons.folder_outlined),
                        title: Text(w.name),
                        subtitle: Text(
                          w.path,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        trailing: w.path == state.root
                            ? const Icon(Icons.check)
                            : null,
                        onTap: () {
                          Navigator.of(sheet).pop();
                          context.read<PipelineCubit>().selectRoot(w.path);
                        },
                      ),
                  ],
                ),
              ),
            ),
      child: Row(
        children: [
          const Icon(Icons.folder_outlined, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.uiText('Workspace', 'Workspace'),
                  style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  current?.name ?? (state.demo ? 'demo' : state.root),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          if (workspaces.length > 1) const Icon(Icons.unfold_more, size: 20),
        ],
      ),
    );
  }
}

/// One blueprint: where it is, and whether it waits for the owner.
class BlueprintTile extends StatelessWidget {
  const BlueprintTile(this.blueprint, {super.key});
  final BlueprintSummary blueprint;

  @override
  Widget build(BuildContext context) {
    final b = blueprint;
    final scheme = Theme.of(context).colorScheme;
    final (label, color) = _headline(context, b);
    return Panel(
      accent: b.needsOwner ? AppColors.ask : null,
      onTap: () => context.openBlueprint(b.name),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  b.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Pill(label, color),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            [
              if (b.platform.isNotEmpty) b.platform,
              if (b.cardsTotal > 0)
                context.uiText(
                  '${b.cardsDone}/${b.cardsTotal} tugas selesai',
                  '${b.cardsDone}/${b.cardsTotal} tasks done',
                ),
              if (b.updatedMs > 0) agoText(context, b.updatedMs),
            ].join(' · '),
            style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          GateStrip(b),
        ],
      ),
    );
  }

  static (String, Color) _headline(BuildContext context, BlueprintSummary b) {
    if (b.question) {
      return (
        context.uiText('Pertanyaan menunggu', 'Question waiting'),
        AppColors.ask,
      );
    }
    for (final s in reviewStages) {
      if (b.status(s) == 'seri') {
        return (
          context.uiText(
            '${stageLabel(context, s)} seri',
            '${stageLabel(context, s)} tie',
          ),
          AppColors.ask,
        );
      }
    }
    if (b.cardsBlocked > 0) {
      return (
        context.uiText(
          '${b.cardsBlocked} terblokir',
          '${b.cardsBlocked} blocked',
        ),
        Theme.of(context).colorScheme.error,
      );
    }
    if (b.finished) {
      return (context.uiText('Selesai', 'Done'), AppColors.done);
    }
    if (b.running) return ('Orchestrator', AppColors.busy);
    for (final s in reviewStages) {
      if (b.status(s) == 'berjalan') {
        return (
          context.uiText(
            'Review ${stageLabel(context, s)}',
            '${stageLabel(context, s)} review',
          ),
          AppColors.busy,
        );
      }
    }
    if (b.stage != 'selesai' && b.stage.isNotEmpty) {
      return ('Interview', AppColors.busy);
    }
    return (context.uiText('Siap lanjut', 'Ready'), AppColors.accent);
  }
}
