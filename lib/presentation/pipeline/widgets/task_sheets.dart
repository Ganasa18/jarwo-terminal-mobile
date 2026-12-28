import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/qa_media.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// A task: dependencies, criteria, the agent's last note, and where it
/// may move. Locked moves show the PC's reason before the owner tries.
Future<void> showTaskDetail(
  BuildContext context, {
  required String name,
  required String id,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _TaskDetail(name: name, id: id),
);

class _TaskDetail extends StatefulWidget {
  const _TaskDetail({required this.name, required this.id});
  final String name, id;

  @override
  State<_TaskDetail> createState() => _TaskDetailState();
}

class _TaskDetailState extends State<_TaskDetail> {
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
    final scheme = Theme.of(context).colorScheme;
    final online = state.canAct(PipelineCaps.control);
    final busy = state.busy.contains('move:${c.id}');
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: .8,
      maxChildSize: .95,
      builder: (context, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          Row(
            children: [
              Text(
                c.id,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 8),
              Pill(c.priority, AppColors.accent),
              const SizedBox(width: 6),
              Pill(
                cardStatusLabel(context, c.status),
                cardColor(context, c.status),
              ),
              if (c.estimate.isNotEmpty) ...[
                const SizedBox(width: 6),
                Text(
                  c.estimate,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            c.title,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          ),
          if (c.body.isNotEmpty) ...[const SizedBox(height: 8), Text(c.body)],
          if (c.deps.isNotEmpty) ...[
            FieldLabel(context.uiText('Bergantung pada', 'Depends on')),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final d in c.deps)
                  Pill(
                    '$d · ${cardStatusLabel(context, p.card(d)?.status ?? '')}',
                    p.card(d)?.status == 'selesai'
                        ? AppColors.done
                        : AppColors.ask,
                  ),
              ],
            ),
          ],
          _Sessions(card: c),
          if (c.hasQaEvidence)
            QaMonitor(
              card: c,
              root: state.root,
              name: widget.name,
              online: state.online,
              client: state.capabilities.contains('pipeline_qa_media_v1')
                  ? context.read<TerminalCubit>()
                  : null,
            ),
          if (c.findings.isNotEmpty) ...[
            FieldLabel(
              context.uiText(
                'Temuan reviewer AI (${c.revisions}× dikembalikan)',
                'AI reviewer findings (sent back ${c.revisions}×)',
              ),
            ),
            Panel(padding: const EdgeInsets.all(12), child: Text(c.findings)),
          ],
          if (c.notes.isNotEmpty) ...[
            FieldLabel(context.uiText('Riwayat pengerjaan', 'Work history')),
            for (final (i, note) in c.notes.reversed.indexed)
              _HistoryRow(note: note, latest: i == 0),
          ],
          if (c.criteria.isNotEmpty) ...[
            FieldLabel(
              context.uiText('Kriteria selesai', 'Acceptance criteria'),
            ),
            for (final k in c.criteria)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      c.status == 'selesai'
                          ? Icons.check_box
                          : Icons.check_box_outline_blank,
                      size: 18,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(child: Text(k)),
                  ],
                ),
              ),
          ],
          FieldLabel(
            context.uiText('PINDAHKAN KE', 'MOVE TO'),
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

/// The agent, reviewer and tester sessions on a task, as the PC lists
/// them: each opens in Chat; the worker's also shows its changed files.
class _Sessions extends StatelessWidget {
  const _Sessions({required this.card});
  final PipelineCard card;

  @override
  Widget build(BuildContext context) {
    final terminal = context.watch<TerminalCubit>().state;
    final c = card;
    final rows = [
      for (final (id, role) in [
        (c.session, context.uiText('Agen', 'Agent')),
        (c.reviewer, context.uiText('Reviewer AI', 'AI reviewer')),
        (c.tester, 'QA'),
      ])
        if (id.isNotEmpty && terminal.session(id) != null)
          (terminal.session(id)!, role),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    final canDiff = terminal.capabilities.contains('files');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FieldLabel(context.uiText('Sesi', 'Sessions')),
        for (final (session, role) in rows)
          Panel(
            padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$role · ${terminal.agent(session.agent)?.name ?? session.agent}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (session.detail.isNotEmpty)
                        Text(
                          session.detail,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                if (canDiff && session.id == c.session)
                  IconButton(
                    tooltip: context.uiText('File berubah', 'Changed files'),
                    icon: const Icon(Icons.difference_outlined),
                    onPressed: () => unawaited(
                      context.router.push<void>(
                        ChangesRoute(sessionId: session.id),
                      ),
                    ),
                  ),
                IconButton(
                  tooltip: context.uiText('Buka chat', 'Open chat'),
                  icon: const Icon(Icons.chat_bubble_outline),
                  onPressed: () {
                    Navigator.of(context).pop();
                    context.openSession(session.id);
                  },
                ),
              ],
            ),
          ),
      ],
    );
  }
}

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

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.note, required this.latest});
  final String note;
  final bool latest;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Icon(
              Icons.circle,
              size: 8,
              color: latest ? AppColors.accent : scheme.outlineVariant,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              note,
              style: TextStyle(
                color: latest ? scheme.onSurface : scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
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
