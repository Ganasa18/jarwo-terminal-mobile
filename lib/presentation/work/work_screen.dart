import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_state.dart';
import 'package:jarwo_terminal_mobile/presentation/work/qa_view.dart';
import 'package:jarwo_terminal_mobile/presentation/work/tasks_view.dart';
import 'package:jarwo_terminal_mobile/presentation/work/waiting_view.dart';

/// The agents' work in one place: what waits for the owner, the tasks, and
/// their tests. Each view has its own bar with the same switch under it.
@RoutePage()
class WorkScreen extends StatefulWidget {
  const WorkScreen({super.key});

  @override
  State<WorkScreen> createState() => _WorkScreenState();
}

class _WorkScreenState extends State<WorkScreen> {
  /// A view that was never opened asks nothing of the PC.
  final _seen = <WorkView>{};

  @override
  Widget build(BuildContext context) {
    final at = context.select<ShellCubit, WorkView>((s) => s.state.work);
    _seen.add(at);
    return IndexedStack(
      index: at.index,
      children: [
        for (final view in WorkView.values)
          TickerMode(
            enabled: view == at,
            child: !_seen.contains(view)
                ? const SizedBox.shrink()
                : switch (view) {
                    WorkView.waiting => const WaitingView(),
                    WorkView.tasks => const TasksView(),
                    WorkView.qa => const QaView(),
                  },
          ),
      ],
    );
  }
}
