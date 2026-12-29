import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/work_log_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/core/components/list/view_switch.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/main_header.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/workspace_sheet.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/log/log_view.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_scope.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// Every blueprint, and beside it the log of what happens in all of them.
/// The project chosen in the bar is the one of the Work tab.
@RoutePage()
class BlueprintListScreen extends StatefulWidget {
  const BlueprintListScreen({super.key, this.log = false, this.blueprint = ''});

  /// Opened on the log, of this [blueprint] alone when it is named.
  final bool log;
  final String blueprint;

  @override
  State<BlueprintListScreen> createState() => _BlueprintListScreenState();
}

class _BlueprintListScreenState extends State<BlueprintListScreen> {
  late bool _log = widget.log;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => WorkLogCubit(context.read<PipelineCubit>()),
    child: Builder(builder: _page),
  );

  Widget _page(BuildContext context) {
    final l = context.interfaceLanguage;
    final scope = WorkScope.of(context);
    final state = scope.pipeline;
    final boards = [
      for (final b in blueprintsOf(state))
        if (scope.root.isEmpty || b.$1 == scope.root) b,
    ];
    if (_log) {
      context.read<WorkLogCubit>().watch({for (final b in boards) b.$1});
    }
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: ShellTitle(
          title: l.text('Semua blueprint', 'All blueprints'),
          subtitle:
              '${scope.name(context)} / '
              '${connectionText(context, scope.terminal)}',
          connected: scope.terminal.connected,
          onTap: () => unawaited(chooseProject(context)),
          tooltip: l.text(
            'Pilih proyek atau sesi',
            'Choose a project or session',
          ),
        ),
        actions: const [SizedBox(width: 16)],
        bottom: ViewSwitch(
          views: const [('Blueprint', null), ('Log', null)],
          at: _log ? 1 : 0,
          onPick: (i) => setState(() => _log = i == 1),
        ),
      ),
      floatingActionButton: !_log && state.canAct(PipelineCaps.interview)
          ? FloatingActionButton(
              tooltip: l.text('Blueprint baru', 'New blueprint'),
              onPressed: () => unawaited(_new(context, scope)),
              child: const Icon(Icons.add),
            )
          : null,
      body: _log
          ? LogView(scope, blueprint: widget.blueprint)
          : _list(context, scope, boards),
    );
  }

  /// With every project shown, first which one it is for.
  Future<void> _new(BuildContext context, WorkScope scope) async {
    if (scope.root.isEmpty && scope.terminal.workspaces.length > 1) {
      if (!await pickWorkspace(context) || !context.mounted) return;
    }
    await context.router.push<void>(const NewBlueprintRoute());
  }

  Widget _list(
    BuildContext context,
    WorkScope scope,
    List<(String, BlueprintSummary)> boards,
  ) {
    final l = context.interfaceLanguage;
    final state = scope.pipeline;
    boards.sort((a, b) {
      if (a.$2.needsOwner != b.$2.needsOwner) return a.$2.needsOwner ? -1 : 1;
      return b.$2.updatedMs.compareTo(a.$2.updatedMs);
    });
    return RefreshIndicator(
      onRefresh: () async {
        if (state.online) {
          await context.read<PipelineCubit>().loadEverywhere();
        } else {
          await context.read<TerminalCubit>().retryNow();
        }
      },
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 96),
        children: [
          const PipelineNotices(),
          if (boards.isEmpty)
            if (state.listLoading)
              const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (state.can(PipelineCaps.read))
              Padding(
                padding: const EdgeInsets.only(top: 40),
                child: EmptyMessage(
                  state.listError ??
                      l.text(
                        'Belum ada blueprint di sini.',
                        'No blueprints here yet.',
                      ),
                  icon: state.listError == null
                      ? Icons.account_tree_outlined
                      : Icons.error_outline,
                ),
              ),
          for (final (root, b) in boards) ...[
            _Row(
              b,
              onTap: () {
                context.read<PipelineCubit>().selectRoot(root);
                context.openBlueprint(b.name);
              },
            ),
            const Divider(height: 1, indent: 16, endIndent: 16),
          ],
        ],
      ),
    );
  }
}

/// A blueprint: its name, how it stands, how far it is.
class _Row extends StatelessWidget {
  const _Row(this.blueprint, {required this.onTap});
  final BlueprintSummary blueprint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final b = blueprint;
    final small = rowDetail(context).copyWith(fontSize: 14);
    final (state, color) = _state(context, b);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 13, 16, 13),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(b.name, style: rowTitle),
                  Text(
                    state,
                    style: small.copyWith(
                      color: color == null
                          ? null
                          : AppColors.ink(context, color),
                    ),
                  ),
                ],
              ),
            ),
            if (b.cardsTotal > 0) ...[
              const SizedBox(width: 12),
              Text(
                context.uiText(
                  '${b.cardsDone} dari ${b.cardsTotal}',
                  '${b.cardsDone} of ${b.cardsTotal}',
                ),
                style: small,
              ),
            ],
            const SizedBox(width: 6),
            Icon(
              Icons.chevron_right,
              size: 22,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
    );
  }

  static (String, Color?) _state(BuildContext context, BlueprintSummary b) {
    final l = context.interfaceLanguage;
    if (b.question) {
      return (
        l.text('Pertanyaan menunggu jawabanmu', 'A question waits for you'),
        AppColors.ask,
      );
    }
    for (final s in reviewStages) {
      final name = stageLabel(context, s);
      if (b.status(s) == 'seri') {
        return (
          l.text(
            '$name menunggu keputusanmu',
            'The ${s == 'alur' ? 'flow' : name} waits for your decision',
          ),
          AppColors.ask,
        );
      }
      if (b.status(s) == 'berjalan') {
        return (
          l.text('Review $name berjalan', '$name review running'),
          AppColors.busy,
        );
      }
    }
    if (b.finished) return (l.text('Selesai', 'Done'), AppColors.done);
    final blocked = b.cardsBlocked == 0
        ? ''
        : l.text(
            ', ${b.cardsBlocked} terblokir',
            ', ${b.cardsBlocked} blocked',
          );
    if (b.running) {
      return (l.text('Berjalan', 'Running') + blocked, AppColors.busy);
    }
    if (b.issueRunning) {
      return (l.text('Issue sedang ditulis', 'Writing issues'), AppColors.busy);
    }
    if (b.cardsTotal > 0) {
      return (
        l.text('Berhenti', 'Stopped') + blocked,
        blocked.isEmpty ? null : AppColors.ask,
      );
    }
    if (b.stage != 'selesai' && b.stage.isNotEmpty) {
      return (
        l.text('Interview berjalan', 'Interview running'),
        AppColors.busy,
      );
    }
    return (l.text('Siap lanjut', 'Ready to go on'), null);
  }
}
