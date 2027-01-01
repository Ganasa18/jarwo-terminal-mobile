import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_steps.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/road.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_log.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/log/log_box.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/road/road_view.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/road/road_words.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/road_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/run_agents.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/step_row.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_scope.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// A blueprint with tasks: how far it is and whether its agents run, how many
/// tasks stand at each station, and the last lines of the log.
class BlueprintProgress extends StatelessWidget {
  const BlueprintProgress({
    super.key,
    required this.root,
    required this.p,
    required this.spec,
    required this.steps,
    required this.onStep,
    this.setup,
  });
  final String root;
  final PipelineSnapshot p;
  final BlueprintSpec? spec;
  final AgentSetup? setup;
  final List<PipelineStep> steps;
  final ValueChanged<PipelineStep> onStep;

  /// Where each task of the board stands, and whether it stopped there.
  List<(String, bool)> _tasks(BuildContext context) {
    for (final (r, b) in blueprintsOf(context.watch<PipelineCubit>().state)) {
      if (r != root || b.name != p.name) continue;
      if (b.roads case final roads? when roads.isNotEmpty) {
        return [
          for (final road in roads)
            road.finished
                ? ('done', false)
                : (road.here.key, road.here.state == RoadState.stop),
        ];
      }
    }
    return [
      for (final c in p.cards)
        switch (c.status) {
          'terblokir' => ('work', true),
          'dikerjakan' => ('work', false),
          'review' => ('review', false),
          'qa' => ('qa', false),
          'selesai' => ('done', false),
          _ => ('queue', false),
        },
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    final done = p.count('selesai'), all = p.cards.length;
    final running = p.orchestrator.running, finished = done == all;
    final before = [
      for (final s in steps)
        if (s.key != StepKey.tasks) s,
    ];
    final tasks = _tasks(context);
    int count(String key) => tasks.where((t) => t.$1 == key).length;
    String many(int n) => l.text('$n tugas', n == 1 ? '1 task' : '$n tasks');
    final queued = count('queue'), share = count('done') * 100 ~/ tasks.length;

    RoadSign station(String key) {
      final n = count(key);
      final stopped = tasks.where((t) => t.$1 == key && t.$2).length;
      return RoadSign(
        stopLook(l, key).$1,
        stopLook(l, key).$2,
        key == 'done'
            ? l.text(
                '${count(key)} dari ${many(tasks.length)}',
                '${count(key)} of ${many(tasks.length)}',
              )
            : [
                if (n > 0) many(n),
                if (stopped > 0)
                  l.text('$stopped berhenti', '$stopped stopped'),
                if (key == 'work' && queued > 0)
                  l.text('$queued antre', '$queued queued'),
                if (n == 0 && (key != 'work' || queued == 0))
                  l.text('Kosong', 'Empty'),
              ].join(', '),
        finished
            ? RoadState.done
            : key == 'done' || n == 0
            ? RoadState.later
            : stopped > 0
            ? RoadState.stop
            : RoadState.now,
        onTap: () => context.showTasks(p.name),
      );
    }

    final signs = [
      RoadSign(
        Icons.description_outlined,
        l.text('Rencana', 'Plan'),
        l.text(
          '${before.where((s) => s.state == StepStatus.done).length} langkah selesai',
          '${stepsText(l, before.where((s) => s.state == StepStatus.done).length)} done',
        ),
        RoadState.done,
        onTap: () => unawaited(_steps(context, before)),
      ),
      for (final key in ['work', 'review', 'qa', 'done']) station(key),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 16, 20),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(p.name, style: roadTitle),
                    const SizedBox(height: 4),
                    Text(
                      finished
                          ? l.text('Selesai', 'Done')
                          : running
                          ? l.text('$share% selesai', '$share% done')
                          : l.text(
                              'Berhenti, $share% selesai',
                              'Stopped, $share% done',
                            ),
                      style: rowDetail(context).copyWith(fontSize: 14.5),
                    ),
                  ],
                ),
              ),
              if (!finished || running) ...[
                const SizedBox(width: 12),
                RunButton(small: true, running: running, on: [(root, p.name)]),
              ],
            ],
          ),
        ),
        RoadView(
          signs,
          // As far as any task has come.
          reach: signs
              .lastIndexWhere((s) => s.state != RoadState.later)
              .clamp(0, signs.length - 1),
        ),
        const SizedBox(height: 12),
        for (final s in before)
          if (s.state == StepStatus.owner) ...[
            const _Line(),
            _Open(
              stepTitle(context, s.key),
              l.text('Menunggu keputusanmu', 'Waits for your decision'),
              onTap: () => onStep(s),
            ),
          ],
        const _Line(),
        LogBox(root: root, blueprint: p.name),
        if (setup case final s?)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Text(setupText(context, s), style: rowDetail(context)),
          ),
      ],
    );
  }

  Future<void> _steps(BuildContext context, List<PipelineStep> before) async {
    final step = await showModalBottomSheet<PipelineStep>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * .8,
      ),
      builder: (sheet) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(bottom: 12),
          children: [
            for (final s in before)
              StepRow(
                s,
                p: p,
                spec: spec,
                onOpen: () => Navigator.of(sheet).pop(s),
              ),
          ],
        ),
      ),
    );
    if (step != null) onStep(step);
  }
}

class _Line extends StatelessWidget {
  const _Line();

  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, indent: 20, endIndent: 20);
}

/// A step that waits for the owner.
class _Open extends StatelessWidget {
  const _Open(this.title, this.under, {required this.onTap});
  final String title, under;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 13, 16, 13),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(title, style: rowTitle),
                Text(
                  under,
                  style: rowDetail(context).copyWith(
                    fontSize: 14,
                    color: AppColors.ink(context, AppColors.ask),
                  ),
                ),
              ],
            ),
          ),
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
