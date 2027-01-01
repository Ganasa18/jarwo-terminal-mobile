import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/road.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_card.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/road/road_view.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/road/road_words.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/road_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_scope.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// One station entered: its steps, numbered. With a [round] the steps of an
/// earlier round of the work.
@RoutePage()
class StageScreen extends StatelessWidget {
  const StageScreen({
    super.key,
    required this.root,
    required this.name,
    required this.id,
    required this.stop,
    this.round,
  });
  final String root, name, id, stop;
  final int? round;

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    final road = roadOf(context, root, name, id);
    final station = road?.stop(stop);
    final old = round == null
        ? null
        : road?.before.where((r) => r.round == round).firstOrNull;
    final bar = AppBar(
      titleSpacing: 0,
      title: Text(
        road?.name ?? '',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: rowDetail(context).copyWith(fontSize: 15),
      ),
    );
    if (road == null || station == null || (round != null && old == null)) {
      return Scaffold(
        appBar: bar,
        body: RoadGone(name: name),
      );
    }
    final steps = old?.steps ?? station.steps;
    final chat = old == null ? _chat(context, road) : null;
    return Scaffold(
      appBar: bar,
      bottomNavigationBar: chat == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                child: FilledButton.tonal(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                  onPressed: () => context.openSession(chat.$1),
                  child: Text(chat.$2),
                ),
              ),
            ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 20),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  old == null ? stopName(l, stop) : roundName(l, old.round),
                  style: roadTitle,
                ),
                const SizedBox(height: 4),
                Text(
                  old == null ? _under(l, road, station) : roundText(l, old),
                  style: rowDetail(context).copyWith(fontSize: 14.5),
                ),
                if (old == null && station.state.here) ...[
                  const SizedBox(height: 16),
                  ThinProgress(
                    station.done / station.steps.length,
                    color: AppColors.done,
                  ),
                ],
              ],
            ),
          ),
          for (final (i, s) in steps.indexed) _StepRow(i + 1, s),
          if (old == null && stop == 'work' && road.before.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 2),
              child: Text(
                l.text('Sebelumnya', 'Before'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            for (final r in road.before.reversed) _round(context, r),
          ],
        ],
      ),
    );
  }

  String _under(InterfaceLanguage l, Road road, RoadStop s) => [
    if (s.key == 'work' && road.round > 0) roundName(l, road.round),
    if (s.state.here && s.state != RoadState.stop)
      leftText(l, road)
    else
      stopText(l, road, s),
  ].where((v) => v.isNotEmpty).join(', ');

  Widget _round(BuildContext context, RoadRound r) {
    final l = context.interfaceLanguage;
    return InkWell(
      onTap: () => unawaited(
        context.router.push<void>(
          StageRoute(
            root: root,
            name: name,
            id: id,
            stop: stop,
            round: r.round,
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(roundName(l, r.round), style: rowTitle),
                  Text(roundText(l, r), style: rowDetail(context)),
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

  /// The conversation of the agent of this station, while the PC lists it.
  (String, String)? _chat(BuildContext context, Road road) {
    final l = context.interfaceLanguage;
    WorkCard? card;
    for (final (r, b) in blueprintsOf(context.watch<PipelineCubit>().state)) {
      if (r == root && b.name == name) {
        card = b.cards?.where((c) => c.id == road.lead).firstOrNull;
      }
    }
    final (session, label) = switch (stop) {
      'work' => (
        card?.session,
        l.text('Buka chat worker', "Open the worker's chat"),
      ),
      'review' => (
        card?.reviewer,
        l.text('Buka chat reviewer', "Open the reviewer's chat"),
      ),
      _ => (card?.tester, l.text('Buka chat QA', "Open QA's chat")),
    };
    final listed =
        context.watch<TerminalCubit>().state.session(session ?? '') != null;
    return listed ? (session!, label) : null;
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow(this.number, this.step);
  final int number;
  final RoadStep step;

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    final scheme = Theme.of(context).colorScheme;
    final here = step.state.here, later = step.state == RoadState.later;
    final tone = roadTone(context, step.state);
    final under = stepText(l, step);
    const ink = Color(0xff10161a);
    return Container(
      margin: const EdgeInsets.fromLTRB(8, 0, 8, 2),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: here
            ? Color.alphaBlend(
                tone.withValues(alpha: .13),
                Theme.of(context).scaffoldBackgroundColor,
              )
            : null,
      ),
      child: Row(
        children: [
          Container(
            constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
            alignment: Alignment.center,
            width: 38,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: later ? scheme.surfaceContainerHighest : tone,
            ),
            child: step.state == RoadState.done
                ? const Icon(Icons.check_rounded, size: 21, color: ink)
                : Text(
                    '$number',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: later ? scheme.onSurfaceVariant : ink,
                    ),
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  stepName(l, step),
                  style: rowTitle.copyWith(
                    color: later ? scheme.onSurfaceVariant : null,
                    fontWeight: later ? FontWeight.w500 : null,
                  ),
                ),
                if (under.isNotEmpty)
                  Text(
                    under,
                    style: rowDetail(context).copyWith(
                      color: here ? AppColors.ink(context, tone) : null,
                    ),
                  ),
              ],
            ),
          ),
          if (step.id.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Text(
                step.id,
                style: rowDetail(
                  context,
                ).copyWith(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
        ],
      ),
    );
  }
}
