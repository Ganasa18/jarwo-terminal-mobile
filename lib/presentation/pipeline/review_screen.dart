import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/badge/agent_badge.dart';
import 'package:jarwo_terminal_mobile/core/components/label/section_label.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/review_materials.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/review_sheets.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';

/// One review gate (PRD, alur or UI): the material, each reviewer's vote,
/// and the owner's decision. The owner's vote settles the round.
@RoutePage()
class ReviewScreen extends StatelessWidget {
  const ReviewScreen({super.key, required this.name, required this.stage});
  final String name, stage;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PipelineCubit>().state;
    final p = state.openName == name ? state.snapshot : null;
    final spec = state.openName == name ? state.spec : null;
    final title = context.uiText(
      'Review ${stageLabel(context, stage)}',
      '${stageLabel(context, stage)} review',
    );
    if (p == null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ListView(
          children: [
            PipelineNotices(blueprint: name),
            const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
        ),
      );
    }
    final r = p.review(stage);
    final gate = p.gate(stage);
    final writer = spec?.session ?? '';
    final online = state.canAct(PipelineCaps.review);
    final busy = state.busy.contains('decide:$stage');
    final needsRevision =
        (r.status == 'revisi' || r.status == 'ditolak') &&
        r.revisionSentTo.isEmpty;
    final waitingAi =
        r.running && r.ai && r.aiVotes.length < r.reviewers.length;
    final approveBlocked = stage == 'ui' && !p.designReady
        ? context.uiText(
            'Belum ada layar desain untuk disetujui.',
            'No design screens to approve yet.',
          )
        : null;

    Future<void> approve() => runPipelineAction(
      context,
      PipelineCaps.review,
      PipelineAction('pipeline_review_decide', {
        'name': name,
        'stage': stage,
        'verdict': 'setuju',
        'notes': '',
        'round': r.round,
      }, key: 'decide:$stage'),
      label: context.uiText(
        'Setujui ${stageLabel(context, stage)}',
        'Approve ${stageLabel(context, stage)}',
      ),
      success: context.uiText(
        '${stageLabel(context, stage)} disetujui.',
        '${stageLabel(context, stage)} approved.',
      ),
    );

    void revise({required bool decided}) => unawaited(
      showReviseSheet(
        context,
        name: name,
        stage: stage,
        review: r,
        writer: writer,
        decided: decided,
      ),
    );

    final sticky = gate.isNotEmpty || r.approved
        ? null
        : needsRevision
        ? StickyBar(
            note: context.uiText(
              'Keputusan revisi tersimpan. Kirim catatannya ke agen agar dokumen diperbaiki.',
              'The revise decision is saved. Send the notes to an agent to fix the document.',
            ),
            children: [
              FilledButton(
                onPressed: online ? () => revise(decided: true) : null,
                child: Text(
                  context.uiText(
                    'Kirim revisi ke agen',
                    'Send revision to an agent',
                  ),
                ),
              ),
            ],
          )
        : StickyBar(
            note: waitingAi
                ? context.uiText(
                    'Reviewer AI belum selesai. Keputusanmu tetap bisa diberikan sekarang dan menentukan hasil.',
                    'AI reviewers are not finished. You can still decide now; your decision settles it.',
                  )
                : approveBlocked,
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: online && !busy
                          ? () => revise(decided: false)
                          : null,
                      child: Text(
                        context.uiText('Minta revisi', 'Request revision'),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton(
                      onPressed: online && !busy && approveBlocked == null
                          ? () => unawaited(approve())
                          : null,
                      child: BusyLabel(
                        context.uiText(
                          'Setujui ${stageLabel(context, stage)}',
                          'Approve ${stageLabel(context, stage)}',
                        ),
                        busy: busy,
                      ),
                    ),
                  ),
                ],
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(context).colorScheme.error,
                ),
                onPressed: online && !busy
                    ? () => unawaited(
                        confirmReject(
                          context,
                          name: name,
                          stage: stage,
                          round: r.round,
                        ),
                      )
                    : null,
                child: Text(
                  context.uiText(
                    'Tolak ${stageLabel(context, stage)}',
                    'Reject ${stageLabel(context, stage)}',
                  ),
                ),
              ),
            ],
          );

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      bottomNavigationBar: sticky,
      body: RefreshIndicator(
        onRefresh: context.read<PipelineCubit>().refreshOpen,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            PipelineNotices(blueprint: name),
            _Banner(review: r, gate: gate, stage: stage),
            _section(
              context,
              context.uiText('BAHAN REVIEW', 'REVIEW MATERIAL'),
            ),
            switch (stage) {
              'prd' => PrdMaterial(name: name, spec: spec),
              'alur' => FlowMaterial(name: name, p: p),
              _ => UiMaterial(name: name, p: p, writer: writer),
            },
            if (r.lastVotes.isNotEmpty || r.ai) ...[
              _section(
                context,
                r.ai
                    ? context.uiText(
                        'SUARA REVIEWER · ${r.aiVotes.length}/${r.reviewers.length} MASUK',
                        'REVIEWER VOTES · ${r.aiVotes.length}/${r.reviewers.length} IN',
                      )
                    : context.uiText('KEPUTUSAN', 'DECISION'),
              ),
              for (final v in r.lastVotes)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: _VoteCard(v),
                ),
              if (waitingAi)
                for (var i = r.aiVotes.length; i < r.reviewers.length; i++)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Panel(
                      padding: const EdgeInsets.all(12),
                      child: Row(
                        children: [
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            context.uiText(
                              'Reviewer ${i + 1} masih membaca…',
                              'Reviewer ${i + 1} is still reading…',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
            ],
            if (gate.isEmpty) ...[
              _section(context, context.uiText('PUTARAN', 'ROUND')),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: online && !r.running
                          ? () => unawaited(
                              showVoteSheet(
                                context,
                                name: name,
                                stage: stage,
                                suggested: p.settings.reviewersFor(stage),
                              ),
                            )
                          : null,
                      icon: const Icon(Icons.how_to_vote_outlined, size: 18),
                      label: Text(
                        r.round > 0
                            ? context.uiText(
                                'Voting AI lagi',
                                'Vote again with AI',
                              )
                            : context.uiText(
                                'Mulai voting AI',
                                'Start AI vote',
                              ),
                      ),
                    ),
                    for (final (i, id) in r.reviewers.indexed)
                      if (context.watch<TerminalCubit>().state.session(id) !=
                          null)
                        OutlinedButton.icon(
                          onPressed: () => context.openSession(id),
                          icon: const Icon(Icons.terminal, size: 18),
                          label: Text(
                            context.uiText(
                              'Sesi reviewer ${i + 1}',
                              'Reviewer session ${i + 1}',
                            ),
                          ),
                        ),
                  ],
                ),
              ),
              if (r.history.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  child: Text(
                    [
                      for (final h in r.history.reversed)
                        context.uiText(
                          'Putaran ${h.round}: ${reviewStatusLabel(context, h.status).toLowerCase()}',
                          'Round ${h.round}: ${reviewStatusLabel(context, h.status).toLowerCase()}',
                        ),
                    ].join(' · '),
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  static Widget _section(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
    child: SectionLabel(text),
  );
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.review,
    required this.gate,
    required this.stage,
  });
  final PipelineReview review;
  final String gate, stage;

  @override
  Widget build(BuildContext context) {
    final r = review;
    final color = gate.isNotEmpty
        ? Theme.of(context).colorScheme.onSurfaceVariant
        : reviewColor(context, r.status);
    final (title, body) = gate.isNotEmpty
        ? (context.uiText('Belum bisa direview', 'Not ready for review'), gate)
        : switch (r.status) {
            'seri' => (
              context.uiText('Suara seri', 'Tied vote'),
              context.uiText(
                'Reviewer AI terbelah. Keputusanmu yang menentukan.',
                'The AI reviewers are split. Your decision settles it.',
              ),
            ),
            'berjalan' => (
              context.uiText(
                'Voting berjalan · putaran ${r.round}',
                'Voting · round ${r.round}',
              ),
              r.ai
                  ? context.uiText(
                      'Reviewer AI membaca bahan di PC.',
                      'AI reviewers are reading on the PC.',
                    )
                  : context.uiText(
                      'Menunggu keputusanmu.',
                      'Waiting for your decision.',
                    ),
            ),
            'disetujui' => (
              context.uiText('Disetujui', 'Approved'),
              context.uiText(
                'Tahap berikutnya sudah terbuka.',
                'The next step is open.',
              ),
            ),
            'dilewati' => (
              context.uiText('Review UI dilewati', 'UI review skipped'),
              context.uiText(
                'Issue bisa dibuat tanpa desain.',
                'Issues can be generated without a design.',
              ),
            ),
            'revisi' || 'ditolak' => (
              reviewStatusLabel(context, r.status),
              r.revisionSentTo.isEmpty
                  ? context.uiText(
                      'Catatan belum dikirim ke agen.',
                      'The notes are not sent to an agent yet.',
                    )
                  : context.uiText(
                      'Dikirim ke agen ${agoText(context, r.revisionSentAt)}. Mulai putaran baru setelah agen selesai.',
                      'Sent to an agent ${agoText(context, r.revisionSentAt)}. Start a new round when it is done.',
                    ),
            ),
            _ => (
              context.uiText('Belum dimulai', 'Not started'),
              context.uiText(
                'Setujui langsung, atau mulai voting AI dengan 2–5 reviewer.',
                'Approve directly, or start an AI vote with 2–5 reviewers.',
              ),
            ),
          };
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: .5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(body, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }
}

class _VoteCard extends StatelessWidget {
  const _VoteCard(this.vote);
  final PipelineVote vote;

  @override
  Widget build(BuildContext context) {
    final terminal = context.watch<TerminalCubit>().state;
    final v = vote;
    final scheme = Theme.of(context).colorScheme;
    return Panel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (v.byOwner)
                const Icon(Icons.person_outline, size: 22)
              else
                AgentBadge(
                  profile: terminal.agent(v.agent),
                  id: v.agent.isEmpty ? 'ai' : v.agent,
                ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  v.byOwner
                      ? context.uiText('Kamu (pemilik)', 'You (owner)')
                      : terminal.agent(v.agent)?.name ??
                            (v.agent.isEmpty ? 'AI' : v.agent),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Pill(
                verdictLabel(context, v.verdict),
                verdictColor(context, v.verdict),
              ),
            ],
          ),
          if (v.notes.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(v.notes.trim()),
          ],
          for (final f in v.findings)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.circle, size: 6, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(f, style: const TextStyle(fontSize: 13)),
                  ),
                ],
              ),
            ),
          if (v.at > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                agoText(context, v.at),
                style: TextStyle(
                  fontSize: 11.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
