import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/qa_media.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// Where a task may move. Locked moves show the PC's reason before the owner
/// tries.
Future<void> showMoveTask(
  BuildContext context, {
  required String name,
  required String id,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => _MoveTask(name: name, id: id),
);

class _MoveTask extends StatefulWidget {
  const _MoveTask({required this.name, required this.id});
  final String name, id;

  @override
  State<_MoveTask> createState() => _MoveTaskState();
}

class _MoveTaskState extends State<_MoveTask> {
  String _to = '';

  Future<void> _move() async {
    final ok = await runPipelineAction(
      context,
      PipelineCaps.control,
      PipelineAction('pipeline_card_move', {
        'name': widget.name,
        'id': widget.id,
        'status': _to,
      }, key: 'move:${widget.id}'),
      label: context.uiText('Pindahkan ${widget.id}', 'Move ${widget.id}'),
      success: context.uiText(
        '${widget.id} → ${cardStatusLabel(context, _to)}',
        '${widget.id} → ${cardStatusLabel(context, _to)}',
      ),
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PipelineCubit>().state;
    final p = state.snapshot;
    final c = p?.card(widget.id);
    if (p == null || c == null) {
      return const SafeArea(
        child: SizedBox(
          height: 160,
          child: Center(child: CircularProgressIndicator()),
        ),
      );
    }
    final online = state.canAct(PipelineCaps.control);
    final busy = state.busy.contains('move:${c.id}');
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        children: [
          Text(c.title, style: rowTitle),
          FieldLabel(
            context.uiText('Pindahkan ke', 'Move to'),
            hint: c.locked
                ? context.uiText(
                    'Agen sedang mengerjakan tugas ini. Hentikan sesinya di PC dulu bila ingin memindahkan.',
                    'An agent is working on this task. Stop its session on the PC first to move it.',
                  )
                : null,
          ),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.6,
            children: [
              for (final s in cardStatuses)
                _MoveOption(
                  label: cardStatusLabel(context, s),
                  reason: s == c.status
                      ? null
                      : _reason(context, p.moveBlock(c, s)),
                  current: s == c.status,
                  selected: _to == s,
                  onTap: () => setState(() => _to = s),
                ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed:
                !online || busy || _to.isEmpty || p.moveBlock(c, _to) != null
                ? null
                : () => unawaited(_move()),
            child: BusyLabel(
              _to.isEmpty
                  ? context.uiText('Pilih status tujuan', 'Choose a status')
                  : context.uiText(
                      'Pindahkan ke ${cardStatusLabel(context, _to)}',
                      'Move to ${cardStatusLabel(context, _to)}',
                    ),
              busy: busy,
            ),
          ),
        ],
      ),
    );
  }

  /// The domain speaks Indonesian; translate the known hints.
  String? _reason(BuildContext context, String? block) {
    if (block == null) return null;
    if (block.startsWith('Dikunci')) {
      return context.uiText(block, 'Locked while an agent works');
    }
    if (block.startsWith('Tugas lain')) {
      return context.uiText(block, 'Other tasks use its result');
    }
    if (block.endsWith('belum selesai.')) {
      return context.uiText(
        block,
        '${block.replaceAll(' belum selesai.', '')} not done',
      );
    }
    return block;
  }
}

/// The QA of a task in a VM: the screen while it runs, then its recordings.
class QaMonitor extends StatelessWidget {
  const QaMonitor({
    super.key,
    required this.card,
    required this.root,
    required this.name,
    required this.online,
    required this.client,
  });
  final PipelineCard card;
  final String root, name;
  final bool online;
  final TerminalCubit? client;

  @override
  Widget build(BuildContext context) {
    final c = card;
    final scheme = Theme.of(context).colorScheme;
    final running = c.inQa && c.tester.isNotEmpty;
    final held = c.holdUntil > DateTime.now().millisecondsSinceEpoch;
    final state = running
        ? context.uiText('Sedang diuji di VM', 'Being tested in a VM')
        : c.inQa
        ? held
              ? context.uiText('QA ditunda', 'QA on hold')
              : context.uiText('Menunggu antrean QA', 'Waiting in the QA queue')
        : c.status == 'terblokir'
        ? context.uiText('Terblokir', 'Blocked')
        : c.status == 'selesai'
        ? context.uiText('Selesai', 'Completed')
        : context.uiText('Riwayat QA', 'QA history');

    Widget media([String? recording]) => QaMedia(
      key: ValueKey((root, name, c.id, recording ?? c.tester)),
      live: recording == null,
      times: const [],
      fetch: (offset) => client!.request('pipeline_qa_media', {
        'root': root,
        'name': name,
        'card': c.id,
        'kind': recording == null ? 'screen' : 'video',
        if (recording == null) 'tester': c.tester else 'recording': recording,
        'offset': offset,
      }),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel('QA'),
        Panel(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.science_outlined, color: AppColors.qa),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      state,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (c.qaFails > 0)
                    Pill(
                      context.uiText(
                        '${c.qaFails}× gagal',
                        '${c.qaFails}× failed',
                      ),
                      scheme.error,
                    ),
                ],
              ),
              if (c.qaWhy.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(c.qaWhy),
              ],
              if (running || c.recordings.isNotEmpty) ...[
                const SizedBox(height: 10),
                if (!online || client == null)
                  Text(
                    [
                      if (c.recordings.isNotEmpty)
                        context.uiText(
                          'Rekaman QA di PC: ${c.recordings.length}.',
                          'QA recordings on PC: ${c.recordings.length}.',
                        ),
                      !online
                          ? context.uiText(
                              'Hubungkan kembali ke PC.',
                              'Reconnect to the PC.',
                            )
                          : context.uiText(
                              'Perbarui Jarwo Terminal di PC untuk melihat pratinjau.',
                              'Update Jarwo Terminal on the PC to preview QA.',
                            ),
                    ].join(' '),
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  )
                else ...[
                  if (running) media(),
                  for (var i = c.recordings.length - 1; i >= 0; i--)
                    ExpansionTile(
                      key: ValueKey((root, name, c.id, c.recordings[i])),
                      tilePadding: EdgeInsets.zero,
                      initiallyExpanded:
                          !c.inQa && i == c.recordings.length - 1,
                      leading: const Icon(Icons.movie_outlined),
                      title: Text(
                        context.uiText(
                          'Rekaman ${i + 1}',
                          'Recording ${i + 1}',
                        ),
                      ),
                      children: [media(c.recordings[i])],
                    ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _MoveOption extends StatelessWidget {
  const _MoveOption({
    required this.label,
    required this.reason,
    required this.current,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final String? reason;
  final bool current, selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = !current && reason == null;
    return Material(
      color: selected
          ? AppColors.accent.withValues(alpha: .18)
          : scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? AppColors.accent : scheme.outlineVariant,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (!enabled && !current) ...[
                    Icon(
                      Icons.lock_outline,
                      size: 14,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: enabled || current
                            ? null
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              if (current || reason != null)
                Text(
                  current
                      ? context.uiText('Status sekarang', 'Current status')
                      : reason!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
