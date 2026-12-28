import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/core/components/label/section_label.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// The interview question an agent waits on (`tanya_pengguna`): choose an
/// option, type your own, or skip with the agent's suggestion.
@RoutePage()
class InterviewScreen extends StatefulWidget {
  const InterviewScreen({super.key, required this.name});
  final String name;

  @override
  State<InterviewScreen> createState() => _InterviewScreenState();
}

class _InterviewScreenState extends State<InterviewScreen> {
  final _own = TextEditingController();
  int _questionId = -1;
  int _choice = -1;

  @override
  void dispose() {
    _own.dispose();
    super.dispose();
  }

  void _reset(InterviewQuestion q) {
    _questionId = q.id;
    _choice = q.options.indexWhere((o) => o.recommended);
    if (_choice < 0) _choice = 0;
    _own.clear();
  }

  Future<void> _send(InterviewQuestion q, String answer) async {
    final ok = await runPipelineAction(
      context,
      PipelineCaps.interview,
      PipelineAction('spec_answer', {
        'name': widget.name,
        'id': q.id,
        'answer': answer,
      }, key: 'answer:${q.id}'),
      label: context.uiText('Jawaban', 'Answer'),
      success: context.uiText(
        'Jawaban terkirim ke agen.',
        'Answer sent to the agent.',
      ),
    );
    if (ok && mounted) await context.read<PipelineCubit>().loadList();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PipelineCubit>().state;
    final q = state.questionFor(widget.name);
    final spec = state.openName == widget.name ? state.spec : null;
    if (q != null && q.id != _questionId) _reset(q);
    final other = q == null ? false : _choice == q.options.length;
    final busy = q != null && state.busy.contains('answer:${q.id}');
    final canSend = q != null && state.canAct(PipelineCaps.interview) && !busy;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text('Interview · ${widget.name}')),
      bottomNavigationBar: q == null
          ? null
          : StickyBar(
              children: [
                FilledButton(
                  onPressed: !canSend || (other && _own.text.trim().isEmpty)
                      ? null
                      : () => unawaited(
                          _send(
                            q,
                            other ? _own.text.trim() : q.options[_choice].text,
                          ),
                        ),
                  child: BusyLabel(
                    context.uiText('Kirim jawaban', 'Send answer'),
                    busy: busy,
                  ),
                ),
                OutlinedButton(
                  onPressed: canSend
                      ? () => unawaited(_send(q, InterviewQuestion.skip))
                      : null,
                  child: Text(
                    context.uiText(
                      'Lewati, pakai saran agen',
                      'Skip, use the suggestion',
                    ),
                  ),
                ),
              ],
            ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          PipelineNotices(blueprint: widget.name),
          if (q == null)
            EmptyMessage(
              context.uiText(
                'Tidak ada pertanyaan yang menunggu. Agen sedang bekerja atau '
                    'interview sudah selesai.',
                'No question is waiting. The agent is working or the '
                    'interview is finished.',
              ),
              icon: Icons.check_circle_outline,
            )
          else ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    [
                      if (q.order > 0)
                        context.uiText(
                          'Pertanyaan ${q.order}${q.total > 0 ? ' dari ${q.total}' : ''}',
                          'Question ${q.order}${q.total > 0 ? ' of ${q.total}' : ''}',
                        ),
                      if (q.topic.isNotEmpty) q.topic,
                    ].join(' · '),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (q.total > 0) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (q.order / q.total).clamp(0, 1).toDouble(),
                        minHeight: 6,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    q.question,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.uiText(
                      'Agen menunggu sampai ${q.remainingMinutes(DateTime.now().millisecondsSinceEpoch)} menit lagi. Jawaban dicatat sebagai keputusan.',
                      'The agent waits up to ${q.remainingMinutes(DateTime.now().millisecondsSinceEpoch)} more minutes. Your answer is recorded as a decision.',
                    ),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            RadioGroup<int>(
              groupValue: _choice,
              onChanged: (v) => setState(() => _choice = v ?? _choice),
              child: Column(
                children: [
                  for (final (i, o) in q.options.indexed)
                    _Option(
                      index: i,
                      title: o.text,
                      note: o.note,
                      recommended: o.recommended,
                      selected: _choice == i,
                      onTap: () => setState(() => _choice = i),
                    ),
                  _Option(
                    index: q.options.length,
                    title: context.uiText('Lainnya…', 'Other…'),
                    note: context.uiText(
                      'Tulis jawabanmu sendiri',
                      'Type your own answer',
                    ),
                    recommended: false,
                    selected: other,
                    onTap: () => setState(() => _choice = q.options.length),
                  ),
                ],
              ),
            ),
            if (other)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: TextField(
                  controller: _own,
                  autofocus: true,
                  minLines: 2,
                  maxLines: 6,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: context.uiText('Jawabanmu', 'Your answer'),
                  ),
                ),
              ),
          ],
          if (spec != null && spec.answers.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: SectionLabel(
                context.uiText(
                  'SUDAH DIJAWAB · ${spec.answers.length}',
                  'ANSWERED · ${spec.answers.length}',
                ),
              ),
            ),
            for (final a in spec.answers.reversed)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Panel(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.question,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        a.answer,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.index,
    required this.title,
    required this.note,
    required this.recommended,
    required this.selected,
    required this.onTap,
  });
  final int index;
  final String title, note;
  final bool recommended, selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    child: Panel(
      accent: selected ? AppColors.accent : null,
      padding: const EdgeInsets.fromLTRB(4, 8, 12, 8),
      onTap: onTap,
      child: Row(
        children: [
          Radio<int>(value: index),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (note.isNotEmpty)
                  Text(
                    note,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          if (recommended)
            Pill(
              context.uiText('Disarankan agen', 'Suggested'),
              AppColors.done,
            ),
        ],
      ),
    ),
  );
}
