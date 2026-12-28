import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_state.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';

/// Something that does not go on without the owner.
class Waiting {
  const Waiting({
    required this.icon,
    required this.title,
    required this.where,
    required this.button,
    required this.open,
    this.command = '',
  });
  final IconData icon;
  final String title, where, button, command;
  final void Function(BuildContext context) open;
}

/// What waits for the owner in every workspace, most urgent first:
/// permissions, questions, tied reviews, stopped tasks. Its length is the
/// number on the tab.
List<Waiting> waitingFor(
  BuildContext context,
  TerminalState terminal,
  PipelineState pipeline,
  int now,
) {
  final l = context.interfaceLanguage;
  final review = l.text('Tinjau', 'Review');
  final answer = l.text('Jawab', 'Answer');
  String agentOf(String agent) =>
      terminal.agent(agent)?.name ??
      (agent.isEmpty ? l.text('Agen', 'An agent') : agent);
  String project(String root) =>
      terminal.workspaces.where((w) => w.path == root).firstOrNull?.name ?? '';
  final lists = [
    (pipeline.root, pipeline.blueprints, pipeline.questions),
    for (final MapEntry(:key, :value) in pipeline.elsewhere.entries)
      (key, value.blueprints, value.questions),
  ];
  // The agent's session asks too while its interview question is open.
  final interviews = {
    for (final (_, _, questions) in lists)
      for (final q in questions) q.session,
  };
  return [
    for (final p in terminal.permissions)
      if (!p.expiredAt(now))
        Waiting(
          icon: Icons.gpp_maybe_outlined,
          title: p.command.isEmpty
              ? l.text(
                  '${agentOf(terminal.session(p.sessionId)?.agent ?? '')} minta izin memakai ${p.tool}',
                  '${agentOf(terminal.session(p.sessionId)?.agent ?? '')} asks to use ${p.tool}',
                )
              : l.text(
                  '${agentOf(terminal.session(p.sessionId)?.agent ?? '')} minta izin menjalankan perintah',
                  '${agentOf(terminal.session(p.sessionId)?.agent ?? '')} asks to run a command',
                ),
          command: p.command,
          where: terminal.session(p.sessionId)?.projectName ?? '',
          button: review,
          open: (context) => unawaited(
            context.router.push<void>(
              PermissionRoute(
                sessionId: p.sessionId,
                permissionId: p.permissionId,
              ),
            ),
          ),
        ),
    for (final s in terminal.sessions)
      if (s.alive &&
          s.status == 'ask' &&
          terminal.permissionFor(s.id) == null &&
          !interviews.contains(s.id))
        Waiting(
          icon: Icons.help_outline,
          title: s.detail.isEmpty
              ? l.text(
                  '${agentOf(s.agent)} menunggu jawabanmu',
                  '${agentOf(s.agent)} waits for your answer',
                )
              : s.detail,
          where: [
            agentOf(s.agent),
            s.projectName,
          ].where((v) => v.isNotEmpty).join(' · '),
          button: answer,
          open: (context) => context.openSession(s.id),
        ),
    for (final (root, _, questions) in lists)
      for (final q in questions)
        Waiting(
          icon: Icons.help_outline,
          title: q.question,
          where: [
            'Interview',
            q.blueprint,
            project(root),
          ].where((v) => v.isNotEmpty).join(' · '),
          button: answer,
          open: (context) => _over(
            context,
            root,
            q.blueprint,
            InterviewRoute(name: q.blueprint),
          ),
        ),
    for (final (root, blueprints, _) in lists)
      for (final b in blueprints) ...[
        for (final stage in reviewStages)
          if (b.status(stage) == 'seri')
            Waiting(
              icon: stage == 'ui'
                  ? Icons.palette_outlined
                  : Icons.how_to_vote_outlined,
              title: stage == 'ui'
                  ? l.text(
                      'Desain ${b.name} perlu keputusanmu',
                      'The ${b.name} design needs your decision',
                    )
                  : l.text(
                      '${stageLabel(context, stage)} ${b.name} perlu keputusanmu',
                      '${stageLabel(context, stage)} of ${b.name} needs your decision',
                    ),
              where: [
                l.text('Suara pemeriksa seri', 'The reviewers are tied'),
                project(root),
              ].where((v) => v.isNotEmpty).join(' · '),
              button: l.text('Lihat', 'Look'),
              open: (context) => _over(
                context,
                root,
                b.name,
                ReviewRoute(name: b.name, stage: stage),
              ),
            ),
        if (b.cardsBlocked > 0)
          Waiting(
            icon: Icons.pause_circle_outline,
            title: l.text(
              '${b.cardsBlocked} tugas berhenti, butuh arahanmu',
              b.cardsBlocked == 1
                  ? '1 task stopped and needs your direction'
                  : '${b.cardsBlocked} tasks stopped and need your direction',
            ),
            where: [
              l.text('Tugas', 'Tasks'),
              b.name,
              project(root),
            ].where((v) => v.isNotEmpty).join(' · '),
            button: l.text('Lihat', 'Look'),
            open: (context) {
              context.read<PipelineCubit>().selectRoot(root);
              context.showTasks(b.name);
            },
          ),
      ],
  ];
}

/// The blueprint's overview first, so Back leads to its steps.
void _over(
  BuildContext context,
  String root,
  String name,
  PageRouteInfo route,
) {
  context.read<PipelineCubit>().selectRoot(root);
  context.openBlueprint(name);
  unawaited(context.router.push<void>(route));
}
