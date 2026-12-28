import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';

/// "Jalankan orchestrator": which agent works the backlog, how many at once.
Future<void> showRunOrchestrator(
  BuildContext context, {
  required String name,
  required PipelineSnapshot p,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _RunSheet(name: name, p: p),
);

class _RunSheet extends StatefulWidget {
  const _RunSheet({required this.name, required this.p});
  final String name;
  final PipelineSnapshot p;

  @override
  State<_RunSheet> createState() => _RunSheetState();
}

class _RunSheetState extends State<_RunSheet> {
  late List<String> _agent = [
    if (widget.p.settings.worker.isNotEmpty)
      widget.p.settings.worker
    else if (widget.p.orchestrator.agent.isNotEmpty)
      widget.p.orchestrator.agent,
  ];
  late int _parallel = widget.p.settings.parallel.clamp(1, maxParallel);

  Future<void> _run() async {
    final ok = await runPipelineAction(
      context,
      PipelineCaps.control,
      PipelineAction('pipeline_orchestrate', {
        'name': widget.name,
        'run': true,
        'agent': _agent.first,
        'parallel': _parallel,
      }, key: 'orchestrate'),
      label: context.uiText('Jalankan orchestrator', 'Run orchestrator'),
      success: context.uiText(
        'Orchestrator berjalan di PC.',
        'Orchestrator running on the PC.',
      ),
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PipelineCubit>().state;
    final busy = state.busy.contains('orchestrate');
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        children: [
          Text(
            context.uiText('Jalankan orchestrator', 'Run orchestrator'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          FieldLabel(context.uiText('Agen pengerja', 'Worker agent')),
          AgentChips(
            selected: _agent,
            onChanged: (v) => setState(() => _agent = v),
          ),
          FieldLabel(context.uiText('Tugas paralel', 'Parallel tasks')),
          SegmentedButton<int>(
            segments: [
              for (var i = 1; i <= maxParallel; i++)
                ButtonSegment(value: i, label: Text('$i')),
            ],
            selected: {_parallel},
            showSelectedIcon: false,
            onSelectionChanged: (v) => setState(() => _parallel = v.first),
          ),
          const SizedBox(height: 12),
          Text(
            context.uiText(
              'Orchestrator mengambil tugas Backlog yang dependensinya selesai, urut prioritas. '
                  '${widget.p.ready.length} tugas siap sekarang.',
              'The orchestrator takes backlog tasks whose dependencies are done, by priority. '
                  '${widget.p.ready.length} tasks are ready now.',
            ),
            style: TextStyle(
              fontSize: 12.5,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed:
                !state.canAct(PipelineCaps.control) || busy || _agent.isEmpty
                ? null
                : () => unawaited(_run()),
            child: BusyLabel(
              context.uiText('Mulai orchestrator', 'Start orchestrator'),
              busy: busy,
            ),
          ),
        ],
      ),
    );
  }
}
