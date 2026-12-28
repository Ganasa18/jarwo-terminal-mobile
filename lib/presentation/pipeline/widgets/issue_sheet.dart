import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// "Issue Generator": one agent session turns the approved documents into
/// Kanban issues (pipeline.rs `issues_start`).
Future<void> showIssueSheet(
  BuildContext context,
  String name,
  PipelineSnapshot p,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _IssueSheet(name: name, p: p),
);

class _IssueSheet extends StatefulWidget {
  const _IssueSheet({required this.name, required this.p});
  final String name;
  final PipelineSnapshot p;

  @override
  State<_IssueSheet> createState() => _IssueSheetState();
}

class _IssueSheetState extends State<_IssueSheet> {
  late List<String> _agent = [
    if (widget.p.settings.generator.isNotEmpty) widget.p.settings.generator,
  ];

  Future<void> _start() async {
    final ok = await runPipelineAction(
      context,
      PipelineCaps.control,
      PipelineAction('pipeline_issues_start', {
        'name': widget.name,
        'agent': _agent.first,
      }, key: 'issues'),
      label: 'Issue Generator',
      success: context.uiText(
        'Issue Generator berjalan di PC. Tugas muncul di Kanban saat selesai.',
        'The Issue Generator runs on the PC. Tasks appear on the board when done.',
      ),
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PipelineCubit>().state;
    final busy = state.busy.contains('issues');
    final p = widget.p;
    final steps = [
      context.uiText(
        'Membaca PRD, USER_FLOW, DECISIONS dan kode yang ada',
        'Reads PRD, USER_FLOW, DECISIONS and the existing code',
      ),
      if (p.ui.status == 'disetujui')
        context.uiText(
          'Memakai desain "${p.design}" untuk tugas UI',
          'Uses design "${p.design}" for UI tasks',
        ),
      context.uiText(
        'Memecah jadi issue setengah sampai satu hari kerja, P0–P3',
        'Splits into half-day to one-day issues, P0–P3',
      ),
      context.uiText(
        'Mengirim semua issue ke Kanban sekali jalan',
        'Sends every issue to the board at once',
      ),
    ];
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        children: [
          const Text(
            'Issue Generator',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.lock_open, size: 16, color: AppColors.done),
              const SizedBox(width: 6),
              Text(context.uiText('Gerbang terbuka', 'Gate open')),
            ],
          ),
          FieldLabel(context.uiText('Agen generator', 'Generator agent')),
          AgentChips(
            selected: _agent,
            onChanged: (v) => setState(() => _agent = v),
          ),
          FieldLabel(
            context.uiText('Yang dilakukan agen', 'What the agent does'),
          ),
          for (final (i, s) in steps.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 11,
                    backgroundColor: AppColors.accent.withValues(alpha: .2),
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(s)),
                ],
              ),
            ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed:
                !state.canAct(PipelineCaps.control) || busy || _agent.isEmpty
                ? null
                : () => unawaited(_start()),
            child: BusyLabel(
              context.uiText('Buat issue', 'Generate issues'),
              busy: busy,
            ),
          ),
        ],
      ),
    );
  }
}
