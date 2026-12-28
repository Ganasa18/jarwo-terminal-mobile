import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_state.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/components/badge/agent_badge.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';

/// Who receives a request: a live session in this workspace, or a new
/// session the PC starts with an agent. Sent as `session` or `agent`.
class Receiver {
  const Receiver.session(this.id) : agent = false;
  const Receiver.agent(this.id) : agent = true;
  final String id;
  final bool agent;

  Json get params => agent ? {'agent': id} : {'session': id};

  @override
  bool operator ==(Object other) =>
      other is Receiver && other.id == id && other.agent == agent;
  @override
  int get hashCode => Object.hash(id, agent);
}

/// Live sessions under the workspace root, the writer first.
List<TerminalSession> workspaceSessions(
  TerminalState t,
  String root,
  String writer,
) {
  String norm(String p) => p.replaceAll('\\', '/').toLowerCase();
  final base = norm(root);
  final list =
      t.sessions
          .where(
            (s) => s.alive && (base.isEmpty || norm(s.cwd).startsWith(base)),
          )
          .toList()
        ..sort(
          (a, b) => a.id == writer
              ? -1
              : b.id == writer
              ? 1
              : b.lastMs.compareTo(a.lastMs),
        );
  return list;
}

class ReceiverPicker extends StatelessWidget {
  const ReceiverPicker({
    super.key,
    required this.value,
    required this.onChanged,
    this.writer = '',
  });
  final Receiver? value;
  final ValueChanged<Receiver> onChanged;
  final String writer;

  @override
  Widget build(BuildContext context) {
    final terminal = context.watch<TerminalCubit>().state;
    final pipeline = context.read<PipelineCubit>().state;
    final sessions = workspaceSessions(terminal, pipeline.root, writer);
    final agents = usableAgents(terminal).map((a) => a.id).toList();
    if (agents.isEmpty && pipeline.demo) agents.addAll(['claude', 'codex']);
    return RadioGroup<Receiver>(
      groupValue: value,
      onChanged: (v) => v == null ? null : onChanged(v),
      child: Column(
        children: [
          for (final s in sessions)
            RadioListTile<Receiver>(
              contentPadding: EdgeInsets.zero,
              value: Receiver.session(s.id),
              secondary: AgentBadge(
                profile: terminal.agent(s.agent),
                id: s.agent,
              ),
              title: Text(
                s.title.isEmpty
                    ? s.id
                    : terminal.sessionTitle(s, english: context.english),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                s.id == writer
                    ? context.uiText(
                        'Penulis blueprint · sesi berjalan',
                        'Blueprint writer · live session',
                      )
                    : context.uiText('Sesi berjalan', 'Live session'),
              ),
            ),
          for (final id in agents)
            RadioListTile<Receiver>(
              contentPadding: EdgeInsets.zero,
              value: Receiver.agent(id),
              secondary: AgentBadge(profile: terminal.agent(id), id: id),
              title: Text(
                context.uiText(
                  'Sesi baru · ${terminal.agent(id)?.name ?? id}',
                  'New session · ${terminal.agent(id)?.name ?? id}',
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// The writer's session when it still runs, else the first choice.
  static Receiver? initial(TerminalState t, PipelineState p, String writer) {
    final sessions = workspaceSessions(t, p.root, writer);
    if (sessions.isNotEmpty) return Receiver.session(sessions.first.id);
    final agents = usableAgents(t);
    if (agents.isNotEmpty) return Receiver.agent(agents.first.id);
    return p.demo ? const Receiver.agent('claude') : null;
  }
}

/// "Minta revisi": the decision is saved first, then the notes go to an
/// agent. When [decided] the review already says revise; only send.
Future<void> showReviseSheet(
  BuildContext context, {
  required String name,
  required String stage,
  required PipelineReview review,
  required String writer,
  required bool decided,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _ReviseSheet(
    name: name,
    stage: stage,
    review: review,
    writer: writer,
    decided: decided,
  ),
);

class _ReviseSheet extends StatefulWidget {
  const _ReviseSheet({
    required this.name,
    required this.stage,
    required this.review,
    required this.writer,
    required this.decided,
  });
  final String name, stage, writer;
  final PipelineReview review;
  final bool decided;

  @override
  State<_ReviseSheet> createState() => _ReviseSheetState();
}

class _ReviseSheetState extends State<_ReviseSheet> {
  final _notes = TextEditingController();
  Receiver? _to;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _to = ReceiverPicker.initial(
      context.read<TerminalCubit>().state,
      context.read<PipelineCubit>().state,
      widget.writer,
    );
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  bool get _hasNotes =>
      _notes.text.trim().isNotEmpty || widget.review.hasRevisionNotes;

  Future<void> _send() async {
    final to = _to;
    if (to == null) return;
    setState(() => _sending = true);
    final label = context.uiText(
      'Revisi ${stageLabel(context, widget.stage)}',
      '${stageLabel(context, widget.stage)} revision',
    );
    var ok = widget.decided;
    if (!ok) {
      ok = await runPipelineAction(
        context,
        PipelineCaps.review,
        PipelineAction('pipeline_review_decide', {
          'name': widget.name,
          'stage': widget.stage,
          'verdict': 'revisi',
          'notes': _notes.text.trim(),
          'round': widget.review.round,
        }, key: 'decide:${widget.stage}'),
        label: label,
        success: context.uiText(
          'Keputusan revisi tersimpan.',
          'Revision decision saved.',
        ),
      );
    }
    if (ok && mounted) {
      ok = await runPipelineAction(
        context,
        PipelineCaps.review,
        PipelineAction('pipeline_revise', {
          'name': widget.name,
          'stage': widget.stage,
          'notes': _notes.text.trim(),
          ...to.params,
        }, key: 'revise:${widget.stage}'),
        label: label,
        success: context.uiText(
          'Catatan revisi dikirim ke agen.',
          'Revision notes sent to the agent.',
        ),
      );
    }
    if (!mounted) return;
    setState(() => _sending = false);
    if (ok) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final findings = [
      for (final v in widget.review.lastVotes)
        if (v.verdict != 'setuju') ...[
          if (v.notes.trim().isNotEmpty) v.notes.trim(),
          ...v.findings,
        ],
    ];
    final online = context.watch<PipelineCubit>().state.canAct(
      PipelineCaps.review,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            Text(
              context.uiText(
                'Minta revisi ${stageLabel(context, widget.stage)}',
                'Request ${stageLabel(context, widget.stage)} revision',
              ),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            if (findings.isNotEmpty) ...[
              FieldLabel(
                context.uiText(
                  'Temuan reviewer yang ikut dikirim',
                  'Reviewer findings that are sent',
                ),
              ),
              for (final f in findings)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(Icons.subdirectory_arrow_right, size: 16),
                      ),
                      const SizedBox(width: 6),
                      Expanded(child: Text(f)),
                    ],
                  ),
                ),
            ],
            FieldLabel(
              context.uiText('Catatanmu', 'Your notes'),
              hint: findings.isEmpty
                  ? context.uiText(
                      'Wajib: belum ada temuan reviewer.',
                      'Required: there are no reviewer findings.',
                    )
                  : context.uiText(
                      'Opsional, ditambahkan ke temuan.',
                      'Optional, added to the findings.',
                    ),
            ),
            TextField(
              controller: _notes,
              minLines: 3,
              maxLines: 8,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: context.uiText(
                  'Apa yang harus diubah?',
                  'What should change?',
                ),
              ),
            ),
            FieldLabel(context.uiText('Dikirim ke', 'Send to')),
            ReceiverPicker(
              value: _to,
              writer: widget.writer,
              onChanged: (v) => setState(() => _to = v),
            ),
            const SizedBox(height: 12),
            if (!widget.decided)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  context.uiText(
                    'Keputusan "revisi" disimpan dulu. Bila pengiriman ke agen gagal, '
                        'keputusan tetap tersimpan dan bisa dikirim lagi.',
                    'The "revise" decision is saved first. If sending to the agent '
                        'fails, the decision stays and can be sent again.',
                  ),
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            FilledButton(
              onPressed: !online || _sending || !_hasNotes || _to == null
                  ? null
                  : () => unawaited(_send()),
              child: BusyLabel(
                widget.decided
                    ? context.uiText('Kirim revisi', 'Send revision')
                    : context.uiText(
                        'Simpan & kirim revisi',
                        'Save & send revision',
                      ),
                busy: _sending,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Tolak": a reason is asked first, then the decision is sent.
Future<void> confirmReject(
  BuildContext context, {
  required String name,
  required String stage,
  required int round,
}) async {
  final notes = TextEditingController();
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(
        context.uiText(
          'Tolak ${stageLabel(context, stage)}?',
          'Reject ${stageLabel(context, stage)}?',
        ),
      ),
      content: TextField(
        controller: notes,
        minLines: 2,
        maxLines: 5,
        decoration: InputDecoration(
          labelText: context.uiText('Alasan', 'Reason'),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(false),
          child: Text(context.uiText('Batal', 'Cancel')),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: () => Navigator.of(dialog).pop(true),
          child: Text(context.uiText('Tolak', 'Reject')),
        ),
      ],
    ),
  );
  final reason = notes.text.trim();
  notes.dispose();
  if (confirmed != true || !context.mounted) return;
  await runPipelineAction(
    context,
    PipelineCaps.review,
    PipelineAction('pipeline_review_decide', {
      'name': name,
      'stage': stage,
      'verdict': 'tolak',
      'notes': reason,
      'round': round,
    }, key: 'decide:$stage'),
    label: context.uiText(
      'Tolak ${stageLabel(context, stage)}',
      'Reject ${stageLabel(context, stage)}',
    ),
    success: context.uiText(
      'Ditolak. Kirim revisi bila perlu.',
      'Rejected. Send a revision if needed.',
    ),
  );
}

/// Starts a round: AI voting with 2–5 reviewers, or the owner alone.
Future<void> showVoteSheet(
  BuildContext context, {
  required String name,
  required String stage,
  required List<String> suggested,
  String target = '',
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _VoteSheet(
    name: name,
    stage: stage,
    suggested: suggested,
    target: target,
  ),
);

class _VoteSheet extends StatefulWidget {
  const _VoteSheet({
    required this.name,
    required this.stage,
    required this.suggested,
    required this.target,
  });
  final String name, stage, target;
  final List<String> suggested;

  @override
  State<_VoteSheet> createState() => _VoteSheetState();
}

class _VoteSheetState extends State<_VoteSheet> {
  late List<String> _agents = [...widget.suggested];
  bool _sending = false;

  Future<void> _start(bool ai) async {
    setState(() => _sending = true);
    final ok = await runPipelineAction(
      context,
      PipelineCaps.review,
      PipelineAction('pipeline_review_start', {
        'name': widget.name,
        'stage': widget.stage,
        'mode': ai ? 'ai' : 'manusia',
        'agents': ai ? _agents : const <String>[],
        if (widget.target.isNotEmpty) 'target': widget.target,
      }, key: 'start:${widget.stage}'),
      label: context.uiText(
        'Review ${stageLabel(context, widget.stage)}',
        '${stageLabel(context, widget.stage)} review',
      ),
      success: ai
          ? context.uiText(
              'Reviewer AI dijalankan di PC.',
              'AI reviewers started on the PC.',
            )
          : context.uiText('Review dimulai.', 'Review started.'),
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (ok) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final online = context.watch<PipelineCubit>().state.canAct(
      PipelineCaps.review,
    );
    final count = _agents.length;
    final valid = count >= minReviewers && count <= maxReviewers;
    return SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        children: [
          Text(
            context.uiText(
              'Voting AI ${stageLabel(context, widget.stage)}',
              '${stageLabel(context, widget.stage)} AI vote',
            ),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          FieldLabel(
            context.uiText('Reviewer', 'Reviewers'),
            hint: context.uiText(
              'Pilih 2–5 agen. Tiap agen jalan sebagai sesi sendiri di PC; mayoritas memutuskan, seri kembali ke kamu.',
              'Pick 2–5 agents. Each runs as its own session on the PC; the majority decides, a tie comes back to you.',
            ),
          ),
          AgentChips(
            selected: _agents,
            max: maxReviewers,
            onChanged: (v) => setState(() => _agents = v),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: !online || _sending || !valid
                ? null
                : () => unawaited(_start(true)),
            child: BusyLabel(
              context.uiText(
                'Mulai voting · $count reviewer',
                'Start vote · $count reviewers',
              ),
              busy: _sending,
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: !online || _sending
                ? null
                : () => unawaited(_start(false)),
            child: Text(
              context.uiText(
                'Review sendiri tanpa AI',
                'Review myself without AI',
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// "Ganti desain": which canvas design the UI review looks at.
Future<void> showLinkDesign(
  BuildContext context, {
  required String name,
  required PipelineSnapshot p,
}) => showModalBottomSheet<void>(
  context: context,
  builder: (sheet) => SafeArea(
    child: ListView(
      shrinkWrap: true,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Text(
            context.uiText(
              'Desain untuk review UI',
              'Design for the UI review',
            ),
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
        ),
        if (p.designs.isEmpty)
          EmptyMessage(
            context.uiText(
              'Belum ada desain di kanvas workspace ini.',
              'No canvas design in this workspace yet.',
            ),
            icon: Icons.design_services_outlined,
          ),
        for (final d in p.designs)
          ListTile(
            leading: const Icon(Icons.design_services_outlined),
            title: Text(d),
            trailing: d == p.design ? const Icon(Icons.check) : null,
            onTap: d == p.design
                ? null
                : () {
                    Navigator.of(sheet).pop();
                    unawaited(
                      runPipelineAction(
                        context,
                        PipelineCaps.review,
                        PipelineAction('pipeline_ui_link', {
                          'name': name,
                          'target': d,
                        }, key: 'ui_link'),
                        label: context.uiText('Ganti desain', 'Change design'),
                        success: context.uiText(
                          'Review UI memakai "$d".',
                          'The UI review now uses "$d".',
                        ),
                      ),
                    );
                  },
          ),
      ],
    ),
  ),
);

/// "Minta agen buat desain": a session designs the screens on the canvas.
Future<void> showDesignRequest(
  BuildContext context, {
  required String name,
  required PipelineSnapshot p,
  required String writer,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  builder: (_) => _DesignSheet(name: name, p: p, writer: writer),
);

class _DesignSheet extends StatefulWidget {
  const _DesignSheet({
    required this.name,
    required this.p,
    required this.writer,
  });
  final String name, writer;
  final PipelineSnapshot p;

  @override
  State<_DesignSheet> createState() => _DesignSheetState();
}

class _DesignSheetState extends State<_DesignSheet> {
  late final _target = TextEditingController(
    text: widget.p.design.isEmpty ? widget.name : widget.p.design,
  );
  Receiver? _to;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _to = ReceiverPicker.initial(
      context.read<TerminalCubit>().state,
      context.read<PipelineCubit>().state,
      widget.writer,
    );
  }

  @override
  void dispose() {
    _target.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final to = _to;
    if (to == null) return;
    setState(() => _sending = true);
    final ok = await runPipelineAction(
      context,
      PipelineCaps.review,
      PipelineAction('pipeline_design_ui', {
        'name': widget.name,
        'target': _target.text.trim(),
        'platform': widget.p.platform,
        ...to.params,
      }, key: 'design_ui'),
      label: context.uiText('Minta desain', 'Request design'),
      success: context.uiText(
        'Agen mulai mendesain di kanvas PC.',
        'The agent is designing on the PC canvas.',
      ),
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (ok) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final online = context.watch<PipelineCubit>().state.canAct(
      PipelineCaps.review,
    );
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            Text(
              context.uiText(
                'Minta agen buat desain',
                'Ask an agent to design',
              ),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            FieldLabel(
              context.uiText(
                'Nama desain di kanvas',
                'Design name on the canvas',
              ),
            ),
            TextField(controller: _target, onChanged: (_) => setState(() {})),
            FieldLabel(context.uiText('Dikerjakan oleh', 'Done by')),
            ReceiverPicker(
              value: _to,
              writer: widget.writer,
              onChanged: (v) => setState(() => _to = v),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed:
                  !online ||
                      _sending ||
                      _to == null ||
                      _target.text.trim().isEmpty
                  ? null
                  : () => unawaited(_send()),
              child: BusyLabel(
                context.uiText('Kirim ke agen', 'Send to the agent'),
                busy: _sending,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
