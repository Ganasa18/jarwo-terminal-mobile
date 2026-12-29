import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/add_task_sheet.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/run_orchestrator_sheet.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_scope.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';

typedef _Blueprint = (String root, BlueprintSummary blueprint);

/// What is needed less often than the tasks themselves: let the agents run or
/// pause, add a task, the blueprints, and every test.
class WorkMenu extends StatelessWidget {
  const WorkMenu(this.scope, {super.key});
  final WorkScope scope;

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    final boards = [
      for (final b in blueprintsOf(scope.pipeline))
        if (b.$2.cardsTotal > 0 && (scope.root.isEmpty || b.$1 == scope.root))
          b,
    ];
    final running = boards.where((b) => b.$2.running).toList();
    final idle = boards
        .where((b) => !b.$2.running && b.$2.cardsDone < b.$2.cardsTotal)
        .toList();
    final free = boards.where((b) => b.$2.cardsTotal < maxCards).toList();
    final online = scope.pipeline.canAct(PipelineCaps.control);
    PopupMenuItem<VoidCallback> entry(
      IconData icon,
      String name,
      VoidCallback run,
    ) => PopupMenuItem(
      value: run,
      child: Row(
        children: [
          Icon(icon, size: 21),
          const SizedBox(width: 14),
          Flexible(child: Text(name)),
        ],
      ),
    );
    return PopupMenuButton<VoidCallback>(
      tooltip: l.text('Pilihan lain', 'More options'),
      onSelected: (run) => run(),
      itemBuilder: (_) => [
        if (online && running.isNotEmpty)
          entry(
            Icons.pause,
            l.text('Jeda agen', 'Pause the agents'),
            () => unawaited(_with(context, running, _pause)),
          ),
        if (online && idle.isNotEmpty)
          entry(
            Icons.play_arrow,
            l.text('Jalankan agen', 'Run the agents'),
            () => unawaited(
              _with(
                context,
                idle,
                (context, b) => _opened(context, b, showRunOrchestrator),
              ),
            ),
          ),
        if (online && free.isNotEmpty)
          entry(
            Icons.add,
            l.text('Tambah tugas', 'Add task'),
            () => unawaited(
              _with(
                context,
                free,
                (context, b) => _opened(context, b, showAddTask),
              ),
            ),
          ),
        entry(
          Icons.account_tree_outlined,
          l.text('Semua blueprint', 'All blueprints'),
          () =>
              unawaited(context.router.push<void>(const BlueprintListRoute())),
        ),
        entry(
          Icons.science_outlined,
          l.text('Semua uji', 'All tests'),
          () => unawaited(context.router.push<void>(const TestsRoute())),
        ),
      ],
    );
  }

  /// The only board there is, or the one the owner picks.
  Future<void> _with(
    BuildContext context,
    List<_Blueprint> boards,
    Future<void> Function(BuildContext context, _Blueprint b) then,
  ) async {
    final b = boards.length == 1
        ? boards.first
        : await showModalBottomSheet<_Blueprint>(
            context: context,
            showDragHandle: true,
            isScrollControlled: true,
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * .75,
            ),
            builder: (sheet) => SafeArea(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final b in boards)
                    ListTile(
                      title: Text(b.$2.name),
                      subtitle: Text(
                        [
                          projectName(scope.terminal, b.$1),
                          context.uiText(
                            '${b.$2.cardsDone} dari ${b.$2.cardsTotal} selesai',
                            '${b.$2.cardsDone} of ${b.$2.cardsTotal} done',
                          ),
                        ].where((s) => s.isNotEmpty).join(' · '),
                      ),
                      onTap: () => Navigator.of(sheet).pop(b),
                    ),
                ],
              ),
            ),
          );
    if (b != null && context.mounted) await then(context, b);
  }

  Future<void> _pause(BuildContext context, _Blueprint b) => runPipelineAction(
    context,
    PipelineCaps.control,
    PipelineAction('pipeline_orchestrate', {
      'root': b.$1,
      'name': b.$2.name,
      'run': false,
    }, key: 'orchestrate'),
    label: context.uiText('Jeda', 'Pause'),
    success: context.uiText(
      'Dijeda. Agen yang sedang bekerja menyelesaikan tugasnya dulu.',
      'Paused. Agents already at work finish their task first.',
    ),
  );

  /// These sheets need the whole blueprint, which a list does not have.
  Future<void> _opened(
    BuildContext context,
    _Blueprint b,
    Future<void> Function(
      BuildContext context, {
      required String name,
      required PipelineSnapshot p,
    })
    show,
  ) async {
    final cubit = context.read<PipelineCubit>()..selectRoot(b.$1);
    await cubit.open(b.$2.name);
    if (!context.mounted) return;
    final p = cubit.state.snapshot;
    if (p == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            cubit.state.openError ??
                context.uiText('PC belum menjawab.', 'No answer from the PC.'),
          ),
        ),
      );
      return;
    }
    await show(context, name: b.$2.name, p: p);
    cubit.leave(b.$2.name);
  }
}
