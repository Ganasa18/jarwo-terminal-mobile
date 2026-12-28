import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';

/// "Tambah tugas": a card the owner writes; the PC gives it an ISS id.
Future<void> showAddTask(
  BuildContext context, {
  required String name,
  required PipelineSnapshot p,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _AddTask(name: name, p: p),
);

class _AddTask extends StatefulWidget {
  const _AddTask({required this.name, required this.p});
  final String name;
  final PipelineSnapshot p;

  @override
  State<_AddTask> createState() => _AddTaskState();
}

class _AddTaskState extends State<_AddTask> {
  final _title = TextEditingController();
  final _body = TextEditingController();
  final _criteria = TextEditingController();
  String _priority = 'P2';
  final _deps = <String>{};

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _criteria.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final ok = await runPipelineAction(
      context,
      PipelineCaps.control,
      PipelineAction('pipeline_card_add', {
        'name': widget.name,
        'issue': {
          'judul': _title.text.trim(),
          'deskripsi': _body.text.trim(),
          'kriteria': [
            for (final line in _criteria.text.split('\n'))
              if (line.trim().isNotEmpty)
                line.trim().replaceFirst(RegExp(r'^[-*]\s*'), ''),
          ],
          'prioritas': _priority,
          'tergantung': _deps.toList(),
        },
      }, key: 'card_add'),
      label: context.uiText('Tambah tugas', 'Add task'),
      success: context.uiText(
        'Tugas masuk Backlog.',
        'Task added to the backlog.',
      ),
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PipelineCubit>().state;
    final busy = state.busy.contains('card_add');
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            Text(
              context.uiText('Tambah tugas', 'Add task'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            FieldLabel(context.uiText('Judul', 'Title')),
            TextField(controller: _title, onChanged: (_) => setState(() {})),
            FieldLabel(context.uiText('Deskripsi', 'Description')),
            TextField(controller: _body, minLines: 2, maxLines: 5),
            FieldLabel(
              context.uiText('Kriteria selesai', 'Acceptance criteria'),
              hint: context.uiText('Satu per baris.', 'One per line.'),
            ),
            TextField(controller: _criteria, minLines: 2, maxLines: 6),
            FieldLabel(context.uiText('Prioritas', 'Priority')),
            SegmentedButton<String>(
              segments: [
                for (final p in cardPriorities)
                  ButtonSegment(value: p, label: Text(p)),
              ],
              selected: {_priority},
              showSelectedIcon: false,
              onSelectionChanged: (v) => setState(() => _priority = v.first),
            ),
            if (widget.p.cards.isNotEmpty) ...[
              FieldLabel(context.uiText('Bergantung pada', 'Depends on')),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final c in widget.p.cards)
                    FilterChip(
                      label: Text(c.id),
                      tooltip: c.title,
                      selected: _deps.contains(c.id),
                      onSelected: (on) => setState(
                        () => on ? _deps.add(c.id) : _deps.remove(c.id),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            FilledButton(
              onPressed:
                  !state.canAct(PipelineCaps.control) ||
                      busy ||
                      _title.text.trim().isEmpty
                  ? null
                  : () => unawaited(_add()),
              child: BusyLabel(
                context.uiText('Tambah ke Backlog', 'Add to backlog'),
                busy: busy,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
