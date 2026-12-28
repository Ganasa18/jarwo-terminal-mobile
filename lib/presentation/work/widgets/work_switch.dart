import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/shell/shell_state.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/list/view_switch.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/waiting.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// Waiting · Tasks · QA, with how much waits.
PreferredSizeWidget workSwitch(BuildContext context, WorkView at) {
  final waiting = waitingFor(
    context,
    context.watch<TerminalCubit>().state,
    context.watch<PipelineCubit>().state,
    DateTime.now().millisecondsSinceEpoch,
  ).length;
  return ViewSwitch(
    views: [
      (context.uiText('Menunggu', 'Waiting'), waiting == 0 ? null : waiting),
      (context.uiText('Tugas', 'Tasks'), null),
      ('QA', null),
    ],
    at: at.index,
    alert: (0, AppColors.ink(context, AppColors.ask)),
    onPick: (i) => context.read<ShellCubit>().showWork(WorkView.values[i]),
  );
}
