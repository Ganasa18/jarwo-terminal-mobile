import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/routing/route.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/pipeline/pipeline_repository_impl.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/qa_media.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';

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
              Pill(c.priority, JarwoColors.accent),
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
                        ? JarwoColors.done
                        : JarwoColors.ask,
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
                      Navigator.of(
                        context,
                      ).push<void>(AppRoutes.changes(session.id)),
                    ),
                  ),
                IconButton(
                  tooltip: context.uiText('Buka chat', 'Open chat'),
                  icon: const Icon(Icons.chat_bubble_outline),
                  onPressed: () {
                    Navigator.of(context).pop();
                    AppRoutes.openSession(context, session.id);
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
                  const Icon(Icons.science_outlined, color: JarwoColors.qa),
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
              color: latest ? JarwoColors.accent : scheme.outlineVariant,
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
          ? JarwoColors.accent.withValues(alpha: .18)
          : scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: selected ? JarwoColors.accent : scheme.outlineVariant,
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
