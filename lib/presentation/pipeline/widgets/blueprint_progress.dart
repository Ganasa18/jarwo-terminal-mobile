import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_steps.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/log/log_box.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/step_row.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_row.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// A blueprint with tasks: whether its agents run and how far they are, what
/// waits for the owner, who works on what, and the last lines of the log.
class BlueprintProgress extends StatelessWidget {
  const BlueprintProgress({
    super.key,
    required this.root,
    required this.p,
    required this.spec,
    required this.steps,
    required this.onStep,
  });
  final String root;
  final PipelineSnapshot p;
  final BlueprintSpec? spec;
  final List<PipelineStep> steps;
  final ValueChanged<PipelineStep> onStep;

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    final scheme = Theme.of(context).colorScheme;
    final done = p.count('selesai'), all = p.cards.length;
    final running = p.orchestrator.running;
    final before = [
      for (final s in steps)
        if (s.key != StepKey.tasks) s,
    ];
    final passed = before.where((s) => s.state == StepStatus.done).length;
    final cards = p.cards.where((c) => _now(context, c) != null).toList()
      ..sort((a, b) => _rank(a) - _rank(b));
    final queued = p.count('backlog');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Dot(
                    running
                        ? AppColors.busy
                        : done == all
                        ? AppColors.done
                        : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      running
                          ? l.text('Berjalan', 'Running')
                          : done == all
                          ? l.text('Selesai', 'Done')
                          : l.text('Berhenti', 'Stopped'),
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    l.text('$done dari $all', '$done of $all'),
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: LinearProgressIndicator(
                  value: done / all,
                  minHeight: 6,
                  color: AppColors.ink(context, AppColors.done),
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
              ),
            ],
          ),
        ),
        const _Line(),
        for (final s in before)
          if (s.state == StepStatus.owner) ...[
            _Open(
              stepTitle(context, s.key),
              l.text('Menunggu keputusanmu', 'Waits for your decision'),
              color: AppColors.ask,
              onTap: () => onStep(s),
            ),
            const _Line(),
          ],
        for (final c in cards)
          if (_now(context, c) case (final under, final color)) ...[
            _Open(
              c.title,
              under,
              color: color,
              onTap: () => unawaited(
                context.router.push<void>(TaskRoute(name: p.name, id: c.id)),
              ),
            ),
            const _Line(),
          ],
        _Open(
          l.text('Semua tugas', 'All tasks'),
          queued == 0
              ? l.text('$all tugas', all == 1 ? '1 task' : '$all tasks')
              : l.text(
                  '$queued menunggu giliran',
                  '$queued waiting their turn',
                ),
          onTap: () => context.showTasks(p.name),
        ),
        const _Line(),
        _Open(
          l.text('Dokumen dan review', 'Documents and reviews'),
          l.text('$passed tahap selesai', '$passed steps done'),
          onTap: () => unawaited(_steps(context, before)),
        ),
        const _Line(),
        LogBox(root: root, blueprint: p.name),
      ],
    );
  }

  static int _rank(PipelineCard c) => c.status == 'terblokir'
      ? 0
      : c.forOwner
      ? 1
      : 2;

  /// Who works on [c] and for how long, or that it waits for the owner; null
  /// when neither.
  (String, Color)? _now(BuildContext context, PipelineCard c) {
    final l = context.interfaceLanguage;
    if (c.status == 'terblokir') {
      return (l.text('Terblokir', 'Blocked'), AppColors.ask);
    }
    if (c.forOwner) {
      return (
        l.text('Menunggu keputusanmu', 'Waits for your decision'),
        AppColors.ask,
      );
    }
    final (who, session) = switch (c.status) {
      'dikerjakan' => ('Worker', c.session),
      'review' when c.reviewer.isNotEmpty => ('Reviewer', c.reviewer),
      'qa' when c.tester.isNotEmpty => ('QA', c.tester),
      _ => ('', ''),
    };
    if (who.isEmpty) return null;
    final m =
        context.watch<TerminalCubit>().state.session(session)?.minutes ?? 0;
    return (
      m < 1
          ? who
          : l.text(
              '$who, $m menit',
              '$who, $m ${m == 1 ? 'minute' : 'minutes'}',
            ),
      AppColors.busy,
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

/// One thing to open: what it is and how it stands.
class _Open extends StatelessWidget {
  const _Open(this.title, this.under, {required this.onTap, this.color});
  final String title, under;
  final Color? color;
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
                    color: color == null
                        ? null
                        : AppColors.ink(context, color!),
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
