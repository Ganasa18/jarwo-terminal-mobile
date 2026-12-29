import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_steps.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// One step of a blueprint, from interview to tasks: how it stands, and the
/// way in while it is open.
class StepRow extends StatelessWidget {
  const StepRow(
    this.step, {
    super.key,
    required this.p,
    required this.spec,
    required this.onOpen,
  });
  final PipelineStep step;
  final PipelineSnapshot p;
  final BlueprintSpec? spec;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final locked = step.state == StepStatus.locked;
    final (status, detail) = _describe(context);
    return InkWell(
      onTap: locked ? null : onOpen,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
        child: Row(
          children: [
            StepBadge(StepKey.values.indexOf(step.key) + 1, step.state),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    stepTitle(context, step.key),
                    style: rowTitle.copyWith(
                      color: locked ? scheme.onSurfaceVariant : null,
                    ),
                  ),
                  Text(
                    status,
                    style: rowDetail(context).copyWith(
                      fontSize: 14,
                      color: AppColors.ink(
                        context,
                        stepColor(context, step.state),
                      ),
                    ),
                  ),
                  if (detail.isNotEmpty)
                    Text(detail, style: rowDetail(context)),
                ],
              ),
            ),
            if (!locked)
              Icon(
                Icons.chevron_right,
                size: 22,
                color: scheme.onSurfaceVariant,
              ),
          ],
        ),
      ),
    );
  }

  (String, String) _describe(BuildContext context) {
    final state = step.state;
    if (state == StepStatus.locked) {
      return (
        context.uiText('Terkunci', 'Locked'),
        step.reason.isEmpty
            ? context.uiText(
                'Menunggu tahap sebelumnya.',
                'Waits for the step before.',
              )
            : step.reason,
      );
    }
    switch (step.key) {
      case StepKey.interview:
        final s = spec;
        final q = s?.question;
        return switch (state) {
          StepStatus.owner => (
            context.uiText('Menunggu jawaban', 'Needs your answer'),
            q == null
                ? ''
                : '${q.order > 0 ? context.uiText('Pertanyaan ${q.order}${q.total > 0 ? ' dari ${q.total}' : ''}: ', 'Question ${q.order}${q.total > 0 ? ' of ${q.total}' : ''}: ') : ''}${q.question}',
          ),
          StepStatus.done => (
            context.uiText('Selesai', 'Done'),
            context.uiText(
              '${s?.answers.length ?? 0} jawaban · ${s?.files.length ?? 0} dokumen',
              '${s?.answers.length ?? 0} answers · ${s?.files.length ?? 0} documents',
            ),
          ),
          _ => (
            context.uiText('Agen menulis', 'Agent writing'),
            context.uiText(
              'Agen menganalisis dan menulis dokumen.',
              'The agent is analysing and writing.',
            ),
          ),
        };
      case StepKey.prd || StepKey.alur || StepKey.ui:
        final r = p.review(step.stage);
        final votes = r.ai
            ? context.uiText(
                '${r.aiVotes.length}/${r.reviewers.length} suara AI',
                '${r.aiVotes.length}/${r.reviewers.length} AI votes',
              )
            : '';
        final round = r.round > 0
            ? context.uiText('putaran ${r.round}', 'round ${r.round}')
            : '';
        final extra = switch (r.status) {
          'revisi' ||
          'ditolak' when r.revisionSentTo.isNotEmpty => context.uiText(
            'Revisi dikirim ke agen',
            'Revision sent to an agent',
          ),
          'revisi' || 'ditolak' => context.uiText(
            'Kirim catatan revisi ke agen',
            'Send revision notes to an agent',
          ),
          'seri' => context.uiText(
            'Suara seri: keputusanmu menentukan',
            'Tied vote: your decision settles it',
          ),
          _ => '',
        };
        return (
          reviewStatusLabel(context, r.status),
          [votes, round, extra].where((s) => s.isNotEmpty).join(' · '),
        );
      case StepKey.issues:
        return switch (state) {
          StepStatus.done => (
            context.uiText('Selesai', 'Done'),
            context.uiText(
              '${p.cards.length} issue di Kanban',
              '${p.cards.length} issues on the board',
            ),
          ),
          StepStatus.working => (
            context.uiText('Berjalan', 'Running'),
            context.uiText(
              'Agen menulis issue.',
              'An agent is writing issues.',
            ),
          ),
          _ => (
            context.uiText('Siap', 'Ready'),
            context.uiText(
              'Gerbang terbuka: buat issue dari dokumen.',
              'Gate open: generate issues from the documents.',
            ),
          ),
        };
      case StepKey.tasks:
        final parts = [
          for (final s in cardStatuses)
            if (p.count(s) > 0)
              '${p.count(s)} ${cardStatusLabel(context, s).toLowerCase()}',
        ];
        return (
          switch (state) {
            StepStatus.done => context.uiText('Selesai', 'Done'),
            StepStatus.working => context.uiText('Berjalan', 'Running'),
            StepStatus.owner => context.uiText('Perlu dicek', 'Needs a look'),
            _ => context.uiText('Siap', 'Ready'),
          },
          parts.join(' · '),
        );
    }
  }
}
