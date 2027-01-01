import 'dart:async';
import 'dart:math' as math;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/activity/decision_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_state.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/domain/models/activity/decision.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/road.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_card.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_permission.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_scope.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';

/// One line of the inbox: what it is about, how it stands, since when.
class WorkItem {
  const WorkItem({
    required this.key,
    required this.title,
    required this.state,
    this.at = 0,
    this.needsYou = false,
    this.root = '',
    this.blueprint = '',
    this.sessions = const {},
    this.card,
    this.road,
    this.cards = const [],
    this.permission,
    this.open,
  });

  /// The same for as long as it is about the same thing.
  final String key;
  final String title, state;
  final int at;

  /// It does not go on without the owner.
  final bool needsYou;

  /// The workspace, its blueprint, and the sessions that work on it.
  final String root, blueprint;
  final Set<String> sessions;

  /// What its page shows; without either it [open]s a screen of its own.
  final WorkCard? card;

  /// How far it is, and its issues when they are worked as one; null from an
  /// older PC.
  final Road? road;
  final List<WorkCard> cards;
  final AgentPermission? permission;
  final void Function(BuildContext context)? open;

  bool get hasPage => card != null || permission != null;

  /// Decided a moment ago; its row says the same once the PC has listed it.
  WorkItem settled(String state) => WorkItem(
    key: key,
    title: title,
    state: state,
    at: DateTime.now().millisecondsSinceEpoch,
    root: root,
    blueprint: blueprint,
    sessions: sessions,
    card: card,
    road: road,
    cards: cards,
    permission: permission,
    open: open,
  );
}

/// How a task stands, in one or two words.
String cardState(InterfaceLanguage l, WorkCard c) {
  final last = c.steps.lastOrNull;
  switch (c.status) {
    case 'terblokir':
      return l.text('Terblokir', 'Blocked');
    case 'review' when c.toApprove:
      return l.text('Siap disetujui', 'Ready to approve');
    case 'review' when c.decidedWith.isNotEmpty:
      return l.text(
        'Diperiksa bersama ${c.decidedWith}',
        'Reviewed with ${c.decidedWith}',
      );
    case 'review':
      if (c.steps.isNotEmpty && c.isRevision(c.steps.length - 1)) {
        return c.revisions > 1
            ? l.text(
                'Revisi ${c.revisions} selesai',
                'Changes ${c.revisions} finished',
              )
            : l.text('Revisi selesai', 'Changes finished');
      }
      return c.reviewer.isEmpty
          ? l.text('Menunggu reviewer', 'Waiting for a reviewer')
          : l.text('Sedang direview', 'Under review');
    case 'qa':
      return c.tester.isEmpty
          ? l.text('Masuk QA', 'Sent to QA')
          : l.text('Sedang diuji QA', 'QA is testing it');
    case 'dikerjakan':
      return switch (last?.what) {
        'conflict' => l.text(
          'Memperbaiki bentrok kode',
          'Fixing a code conflict',
        ),
        'tests_failed' => l.text(
          'Memperbaiki tes yang gagal',
          'Fixing failed tests',
        ),
        'changes' when last!.who == 'owner' => l.text(
          'Revisi dikirim ke worker',
          'Changes sent to the worker',
        ),
        'changes' => l.text('Sedang direvisi', 'Making the changes'),
        _ => l.text('Dikerjakan', 'In progress'),
      };
    case 'selesai':
      return last?.who == 'owner' && last?.what == 'approved'
          ? l.text('Disetujui', 'Approved')
          : l.text('Selesai', 'Done');
  }
  return 'Backlog';
}

/// The tasks of a blueprint as its board shows them: issues worked as one
/// package are one.
List<WorkItem> cardItems(
  InterfaceLanguage l,
  String root,
  BlueprintSummary blueprint,
) {
  final cards = {
    for (final c in blueprint.cards ?? const <WorkCard>[]) c.id: c,
  };
  final roads = blueprint.roads;
  if (roads == null || roads.isEmpty) {
    return [
      for (final c in cards.values)
        _cardItem(l, root, blueprint.name, [c], null),
    ];
  }
  return [
    for (final road in roads)
      if ([for (final id in road.cards) ?cards[id]] case final own
          when own.isNotEmpty)
        _cardItem(l, root, blueprint.name, own, road),
  ];
}

/// The item that issue [id] is shown as.
WorkItem? itemOf(
  InterfaceLanguage l,
  String root,
  BlueprintSummary blueprint,
  String id,
) => cardItems(
  l,
  root,
  blueprint,
).where((i) => i.cards.any((c) => c.id == id)).firstOrNull;

WorkItem _cardItem(
  InterfaceLanguage l,
  String root,
  String blueprint,
  List<WorkCard> cards,
  Road? road,
) {
  // The issue that needs the owner speaks for its package.
  final c =
      cards.where((c) => c.forOwner).firstOrNull ??
      cards.where((c) => c.id == road?.lead).firstOrNull ??
      cards.first;
  return WorkItem(
    key: 'card:$root:$blueprint:${cards.first.id}',
    title: road != null && road.merged ? road.name : c.title,
    state: cardState(l, c),
    at: cards.map((c) => c.updated).reduce(math.max),
    needsYou: c.forOwner,
    root: root,
    blueprint: blueprint,
    sessions: {
      for (final c in cards)
        for (final s in [c.session, c.reviewer, c.tester])
          if (s.isNotEmpty) s,
    },
    card: c,
    road: road,
    cards: cards,
  );
}

/// What is older than this many lines is in Tasks.
const _latest = 60;

/// Everything the inbox lists, in its order: what needs the owner first, then
/// the latest news of every task.
List<WorkItem> inboxItems(
  BuildContext context,
  TerminalState terminal,
  PipelineState pipeline,
  List<Decision> answered,
  int now,
) {
  final l = context.interfaceLanguage;
  final permissions = _permissions(l, terminal, now);
  final cards = [
    for (final (root, blueprint) in blueprintsOf(pipeline))
      for (final item in cardItems(l, root, blueprint))
        if (item.card!.status != 'backlog') item,
  ];
  final waiting = [
    ..._questions(context, terminal, pipeline),
    ...cards.where((c) => c.needsYou),
  ]..sort((a, b) => a.at.compareTo(b.at));
  final open = {for (final p in permissions) p.key};
  final rest = [
    ...cards.where((c) => !c.needsYou),
    for (final d in answered)
      if (_said(context, d) case final said when !open.contains(said.key)) said,
  ]..sort((a, b) => b.at.compareTo(a.at));
  return [...permissions, ...waiting, ...rest.take(_latest)];
}

/// How much needs the owner, in every project: the number on the tab.
int needsYou(BuildContext context) => inboxItems(
  context,
  context.watch<TerminalCubit>().state,
  context.watch<PipelineCubit>().state,
  const [],
  DateTime.now().millisecondsSinceEpoch,
).where((i) => i.needsYou).length;

List<WorkItem> workItems(BuildContext context) => inboxItems(
  context,
  context.watch<TerminalCubit>().state,
  context.watch<PipelineCubit>().state,
  context.watch<DecisionCubit>().state,
  DateTime.now().millisecondsSinceEpoch,
);

List<WorkItem> _permissions(
  InterfaceLanguage l,
  TerminalState terminal,
  int now,
) => [
  for (final p in terminal.permissions)
    if (!p.expiredAt(now))
      WorkItem(
        key: 'permission:${p.permissionId}',
        title: p.command.isEmpty
            ? l.text('Memakai ${p.tool}', 'Use ${p.tool}')
            : p.command,
        state: l.text('Minta izin', 'Asks permission'),
        at: terminal.session(p.sessionId)?.lastMs ?? 0,
        needsYou: true,
        sessions: {p.sessionId},
        permission: p,
      ),
];

/// Questions have answers of their own: each opens its own screen.
List<WorkItem> _questions(
  BuildContext context,
  TerminalState terminal,
  PipelineState pipeline,
) {
  final l = context.interfaceLanguage;
  final lists = [
    (pipeline.root, pipeline.questions),
    for (final MapEntry(:key, :value) in pipeline.elsewhere.entries)
      (key, value.questions),
  ];
  // The agent's session asks too while its interview question is open.
  final interviews = {
    for (final (_, questions) in lists)
      for (final q in questions) q.session,
  };
  final answer = l.text('Menunggu jawabanmu', 'Waiting for your answer');
  return [
    for (final s in terminal.sessions)
      if (s.alive &&
          s.status == 'ask' &&
          terminal.permissionFor(s.id) == null &&
          !interviews.contains(s.id))
        WorkItem(
          key: 'session:${s.id}',
          title: s.detail.isEmpty
              ? l.text(
                  '${terminal.agent(s.agent)?.name ?? s.agent} bertanya',
                  '${terminal.agent(s.agent)?.name ?? s.agent} has a question',
                )
              : s.detail,
          state: answer,
          at: s.lastMs,
          needsYou: true,
          sessions: {s.id},
          open: (context) => context.openSession(s.id),
        ),
    for (final (root, questions) in lists)
      for (final q in questions)
        WorkItem(
          key: 'question:${q.id}',
          title: q.question,
          state: answer,
          at: q.at,
          needsYou: true,
          root: root,
          blueprint: q.blueprint,
          sessions: {q.session},
          open: (context) => _over(
            context,
            root,
            q.blueprint,
            InterviewRoute(name: q.blueprint),
          ),
        ),
    for (final (root, b) in blueprintsOf(pipeline)) ...[
      for (final stage in reviewStages)
        if (b.status(stage) == 'seri')
          WorkItem(
            key: 'vote:$root:${b.name}:$stage',
            title: stage == 'ui'
                ? l.text('Desain ${b.name}', 'The ${b.name} design')
                : '${stageLabel(context, stage)} ${b.name}',
            state: l.text(
              'Suara reviewer seri, kamu putuskan',
              'The reviewers are tied, you decide',
            ),
            at: b.updatedMs,
            needsYou: true,
            root: root,
            blueprint: b.name,
            open: (context) => _over(
              context,
              root,
              b.name,
              ReviewRoute(name: b.name, stage: stage),
            ),
          ),
      // A PC that does not list its tasks says only how many stopped.
      if (b.cards == null && b.cardsBlocked > 0)
        WorkItem(
          key: 'stopped:$root:${b.name}',
          title: l.text(
            '${b.cardsBlocked} tugas di ${b.name}',
            b.cardsBlocked == 1
                ? '1 task in ${b.name}'
                : '${b.cardsBlocked} tasks in ${b.name}',
          ),
          state: l.text('Terblokir', 'Blocked'),
          at: b.updatedMs,
          needsYou: true,
          root: root,
          blueprint: b.name,
          open: (context) {
            context.read<PipelineCubit>().selectRoot(root);
            context.showTasks(b.name);
          },
        ),
    ],
  ];
}

/// What the owner settled from this phone.
WorkItem _said(BuildContext context, Decision d) {
  final l = context.interfaceLanguage;
  final (title, answer) = switch (d.kind) {
    DecisionKind.permission => (
      d.subject.isEmpty
          ? l.text('Memakai ${d.tool}', 'Use ${d.tool}')
          : d.subject,
      d.value == 'allow'
          ? l.text('Diizinkan', 'Allowed')
          : l.text('Ditolak', 'Denied'),
    ),
    DecisionKind.answer => (
      d.subject.isEmpty
          ? l.text('Pertanyaan agen', 'An agent’s question')
          : d.subject,
      d.value == InterviewQuestion.skip
          ? l.text('Dilewati', 'Skipped')
          : d.value,
    ),
    DecisionKind.review => (
      d.who == 'ui'
          ? l.text('Desain ${d.subject}', 'The ${d.subject} design')
          : '${stageLabel(context, d.who)} ${d.subject}',
      switch (d.value) {
        'setuju' => l.text('Disetujui', 'Approved'),
        'revisi' => l.text('Revisi diminta', 'Changes requested'),
        _ => l.text('Ditolak', 'Rejected'),
      },
    ),
  };
  return WorkItem(
    key: d.ref.isEmpty ? 'said:${d.at}' : 'permission:${d.ref}',
    title: title,
    state: answer,
    at: d.at,
    root: d.root,
    sessions: {if (d.session.isNotEmpty) d.session},
  );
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
