import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_state.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/list/view_switch.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/main_header.dart';
import 'package:jarwo_terminal_mobile/presentation/work/inbox_view.dart';
import 'package:jarwo_terminal_mobile/presentation/work/tasks_view.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_item.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_menu.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_scope.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// The agents' work: the inbox with what needs the owner first, and the
/// board's lanes. The project or session chosen in the bar is for both.
@RoutePage()
class WorkScreen extends StatelessWidget {
  const WorkScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    final scope = WorkScope.of(context);
    final items = [
      for (final i in workItems(context))
        if (scope.shows(i.root, i.sessions)) i,
    ];
    final waiting = items.where((i) => i.needsYou).length;
    final at = scope.shell.work;
    return Scaffold(
      appBar: shellAppBar(
        context,
        title: l.text('Pekerjaan', 'Work'),
        subtitle:
            '${scope.name(context)} / '
            '${connectionText(context, scope.terminal)}',
        onTitle: () => unawaited(chooseProject(context)),
        titleTooltip: l.text(
          'Pilih proyek atau sesi',
          'Choose a project or session',
        ),
        actions: [
          if (at == WorkView.tasks) ...[
            IconButton(
              tooltip: 'Log',
              onPressed: () => unawaited(
                context.router.push<void>(BlueprintListRoute(log: true)),
              ),
              icon: const Icon(Icons.terminal),
            ),
            WorkMenu(scope),
          ],
        ],
        bottom: ViewSwitch(
          views: [
            ('Inbox', waiting == 0 ? null : waiting),
            (l.text('Tugas', 'Tasks'), null),
          ],
          at: at.index,
          alert: (0, AppColors.ink(context, AppColors.ask)),
          onPick: (i) =>
              context.read<ShellCubit>().showWork(WorkView.values[i]),
        ),
      ),
      body: RefreshIndicator(
        // The list that is shown, not the switch between them.
        notificationPredicate: (n) => n.metrics.axis == Axis.vertical,
        onRefresh: () async {
          final client = context.read<TerminalCubit>();
          if (scope.terminal.connected) {
            client.refresh();
            await context.read<PipelineCubit>().loadEverywhere();
          } else {
            await client.retryNow();
          }
        },
        child: IndexedStack(
          index: at.index,
          children: [
            // A task has a row in both: only the shown one grows into a page.
            for (final (view, child) in [
              (WorkView.inbox, InboxView(items)),
              (WorkView.tasks, TasksView(scope)),
            ])
              HeroMode(
                enabled: view == at,
                child: TickerMode(enabled: view == at, child: child),
              ),
          ],
        ),
      ),
    );
  }
}
