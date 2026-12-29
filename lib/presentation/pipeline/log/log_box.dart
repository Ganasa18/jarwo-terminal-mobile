import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/work_log_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/load_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_log.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/log/log_rows.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';

/// The last lines of one blueprint's log; a tap opens the whole log.
class LogBox extends StatelessWidget {
  const LogBox({super.key, required this.root, required this.blueprint});
  final String root, blueprint;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        WorkLogCubit(context.read<PipelineCubit>())..watch({root}),
    child: BlocBuilder<WorkLogCubit, LoadState<List<BoardLog>>>(
      builder: (context, state) {
        if (state is! Ready<List<BoardLog>>) return const SizedBox.shrink();
        final rows = logRows(context.interfaceLanguage, [
          for (final b in state.data)
            if (b.name == blueprint) b,
        ]);
        if (rows.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Material(
            color: LogColors.back,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
            ),
            child: InkWell(
              onTap: () => unawaited(
                context.router.push<void>(
                  BlueprintListRoute(log: true, blueprint: blueprint),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Log',
                              style: logStyle().copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Icon(
                            Icons.open_in_full,
                            size: 16,
                            color: LogColors.dim,
                          ),
                        ],
                      ),
                    ),
                    for (final row in rows.skip(
                      rows.length > 6 ? rows.length - 6 : 0,
                    ))
                      LogRowView(row),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}
