import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/add_task_sheet.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/run_agents.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_scope.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';

typedef Board = (String root, BlueprintSummary blueprint);

/// The blueprints with tasks in what is shown.
List<Board> boardsOf(WorkScope scope) => [
  for (final b in blueprintsOf(scope.pipeline))
    if (b.$2.cardsTotal > 0 && (scope.root.isEmpty || b.$1 == scope.root)) b,
];

/// The only board there is, or the one the owner picks.
Future<Board?> pickBoard(
  BuildContext context,
  WorkScope scope,
  List<Board> boards,
) async => boards.length == 1
    ? boards.first
    : showModalBottomSheet<Board>(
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

/// What is needed less often than the tasks themselves: another blueprint's
/// agents, a new task, the blueprints, and every test.
class WorkMenu extends StatelessWidget {
  const WorkMenu(this.scope, {super.key});
  final WorkScope scope;

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    final boards = boardsOf(scope);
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
        // The button over the tasks pauses; the others can still be started.
        if (online && idle.isNotEmpty && idle.length < boards.length)
          if (boards.any((b) => b.$2.running))
            entry(
              Icons.play_arrow,
              l.text('Jalankan blueprint lain', 'Run another blueprint'),
              () => unawaited(
                _with(
                  context,
                  idle,
                  (context, b) =>
                      runAgents(context, b.$1, b.$2.name, run: true),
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
          () => unawaited(context.router.push<void>(BlueprintListRoute())),
        ),
        entry(
          Icons.science_outlined,
          l.text('Semua uji', 'All tests'),
          () => unawaited(context.router.push<void>(const TestsRoute())),
        ),
      ],
    );
  }

  Future<void> _with(
    BuildContext context,
    List<Board> boards,
    Future<void> Function(BuildContext context, Board b) then,
  ) async {
    final b = await pickBoard(context, scope, boards);
    if (b != null && context.mounted) await then(context, b);
  }

  /// This sheet needs the whole blueprint, which a list does not have.
  Future<void> _opened(
    BuildContext context,
    Board b,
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
