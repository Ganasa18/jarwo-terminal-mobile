import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/flow_diagram.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/pipeline/pipeline_repository_impl.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';
import 'package:jarwo_terminal_mobile/routing/route.dart';
import 'package:jarwo_terminal_mobile/core/components/widgets.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/document_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/review_sheets.dart';

/// One review gate (PRD, alur or UI): the material, each reviewer's vote,
/// and the owner's decision. The owner's vote settles the round.
class ReviewPage extends StatelessWidget {
  const ReviewPage({super.key, required this.name, required this.stage});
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
              'prd' => _PrdMaterial(name: name, spec: spec),
              'alur' => _FlowMaterial(name: name, p: p),
              _ => _UiMaterial(name: name, p: p, writer: writer),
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
                          onPressed: () => AppRoutes.openSession(context, id),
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

class _DocRow extends StatelessWidget {
  const _DocRow({
    required this.name,
    required this.file,
    required this.subtitle,
  });
  final String name, file, subtitle;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
    onTap: () => readDocument(context, name, file),
    child: Row(
      children: [
        const Icon(Icons.description_outlined),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(file, style: const TextStyle(fontWeight: FontWeight.w600)),
              if (subtitle.isNotEmpty)
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
        TextButton(
          onPressed: () => readDocument(context, name, file),
          child: Text(context.uiText('Baca', 'Read')),
        ),
      ],
    ),
  );
}

class _PrdMaterial extends StatelessWidget {
  const _PrdMaterial({required this.name, required this.spec});
  final String name;
  final BlueprintSpec? spec;

  @override
  Widget build(BuildContext context) {
    final files = spec?.files ?? const <BlueprintFile>[];
    final prd = files.where((f) => f.file == 'PRD.md').firstOrNull;
    final others = files.where((f) => f.file != 'PRD.md').toList();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DocRow(
            name: name,
            file: 'PRD.md',
            subtitle: prd == null ? '' : agoText(context, prd.modifiedMs),
          ),
          if (others.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final f in others)
                  ActionChip(
                    avatar: const Icon(Icons.article_outlined, size: 16),
                    label: Text(f.file),
                    onPressed: () => readDocument(context, name, f.file),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _FlowMaterial extends StatelessWidget {
  const _FlowMaterial({required this.name, required this.p});
  final String name;
  final PipelineSnapshot p;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DocRow(
            name: name,
            file: 'USER_FLOW.md',
            subtitle: context.uiText(
              '${p.flows.length} alur',
              '${p.flows.length} flows',
            ),
          ),
          const SizedBox(height: 8),
          Panel(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (final (i, f) in p.flows.indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  ListTile(
                    dense: true,
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor: JarwoColors.accent.withValues(
                        alpha: .18,
                      ),
                      child: Text(
                        f.code,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    title: Text(
                      f.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      context.uiText('${f.steps} langkah', '${f.steps} steps'),
                    ),
                  ),
                ],
                if (p.flows.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      context.uiText(
                        'Belum ada alur di USER_FLOW.md.',
                        'No flow in USER_FLOW.md yet.',
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (p.diagrams.isNotEmpty &&
              context.select<PipelineCubit, bool>(
                (c) => c.state.can(PipelineCaps.diagram),
              )) ...[
            const SizedBox(height: 12),
            Text(
              context.uiText(
                'Diagram alur dari pemilik',
                'Flow diagrams from the owner',
              ),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Panel(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (final (i, d) in p.diagrams.indexed) ...[
                    if (i > 0) const Divider(height: 1),
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.account_tree_outlined),
                      title: Text(flowDiagramLabel(name, d)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(
                        context,
                      ).push(AppRoutes.flowDiagram(name, d)),
                    ),
                  ],
                ],
              ),
            ),
          ] else if (p.diagrams.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                context.uiText(
                  'Diagram yang diedit pemilik di PC: ${p.diagrams.join(', ')}',
                  'Diagrams the owner edited on the PC: ${p.diagrams.join(', ')}',
                ),
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }
}

class _UiMaterial extends StatefulWidget {
  const _UiMaterial({
    required this.name,
    required this.p,
    required this.writer,
  });
  final String name, writer;
  final PipelineSnapshot p;

  @override
  State<_UiMaterial> createState() => _UiMaterialState();
}

class _UiMaterialState extends State<_UiMaterial> {
  UiManifest? _manifest;
  Object? _error;

  /// Counts the loads, so an answer for an earlier design is dropped.
  int _load = 0;
  final _images = <String, Future<Uint8List?>>{};

  @override
  void initState() {
    super.initState();
    unawaited(_read());
  }

  @override
  void didUpdateWidget(_UiMaterial old) {
    super.didUpdateWidget(old);
    if (old.p.design == widget.p.design) return;
    _manifest = null;
    _error = null;
    _images.clear();
    unawaited(_read());
  }

  /// Until the PC has drawn every screen; those that are ready show meanwhile.
  Future<void> _read() async {
    final load = ++_load;
    if (widget.p.design.isEmpty) return;
    final cubit = context.read<PipelineCubit>();
    while (true) {
      try {
        final next = await cubit.api.uiManifest(cubit.state.root, widget.name);
        if (!mounted || load != _load) return;
        setState(() => _manifest = next);
        if (!next.drawing) return;
      } catch (e) {
        if (!mounted || load != _load) return;
        // Lost halfway: what is shown stays, and it asks again.
        if (_manifest == null) {
          setState(() => _error = e);
          return;
        }
      }
      await Future<void>.delayed(const Duration(seconds: 2));
      if (!mounted || load != _load) return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final state = context.watch<PipelineCubit>().state;
    final online = state.canAct(PipelineCaps.review);
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  p.design.isEmpty
                      ? context.uiText(
                          'Belum ada desain terhubung',
                          'No design linked yet',
                        )
                      : context.uiText(
                          'Desain "${p.design}"',
                          'Design "${p.design}"',
                        ),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              TextButton(
                onPressed: online
                    ? () => unawaited(
                        showLinkDesign(context, name: widget.name, p: p),
                      )
                    : null,
                child: Text(context.uiText('Ganti desain', 'Change design')),
              ),
            ],
          ),
          if (p.design.isNotEmpty)
            Builder(
              builder: (context) {
                final manifest = _manifest;
                if (manifest == null && _error == null) {
                  return SizedBox(
                    height: 120,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 14),
                        Text(
                          context.uiText(
                            'PC sedang menyiapkan gambar layar',
                            'The PC is preparing the screens',
                          ),
                          style: TextStyle(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  );
                }
                final screens = manifest?.screens ?? const <UiScreen>[];
                if (screens.isEmpty) {
                  return Text(
                    _error != null
                        ? uiErrorText(context, _error!)
                        : context.uiText(
                            'Desain belum punya layar.',
                            'The design has no screens yet.',
                          ),
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  );
                }
                final ready = screens.where((s) => s.path.isNotEmpty).length;
                final covered = {for (final s in screens) ...s.flows};
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: 232,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: screens.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (context, i) => _ScreenThumb(
                          screen: screens[i],
                          image: screens[i].path.isEmpty
                              ? null
                              : _images[screens[i].path] ??= context
                                    .read<PipelineCubit>()
                                    .api
                                    .image(screens[i].path),
                        ),
                      ),
                    ),
                    if (manifest!.drawing)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            LinearProgressIndicator(
                              value: ready / screens.length,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              context.uiText(
                                '$ready dari ${screens.length} layar siap',
                                '$ready of ${screens.length} screens ready',
                              ),
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (p.flows.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(
                        context.uiText('CAKUPAN ALUR', 'FLOW COVERAGE'),
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: .7,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final f in p.flows)
                            Pill(
                              '${f.code} ${f.name}',
                              covered.contains(f.code)
                                  ? JarwoColors.done
                                  : JarwoColors.ask,
                              icon: covered.contains(f.code)
                                  ? Icons.check
                                  : Icons.remove,
                            ),
                        ],
                      ),
                    ],
                  ],
                );
              },
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: online
                    ? () => unawaited(
                        showDesignRequest(
                          context,
                          name: widget.name,
                          p: p,
                          writer: widget.writer,
                        ),
                      )
                    : null,
                icon: const Icon(Icons.brush_outlined, size: 18),
                label: Text(
                  context.uiText(
                    'Minta agen buat desain',
                    'Ask an agent to design',
                  ),
                ),
              ),
              if (p.ui.status != 'disetujui' && p.ui.status != 'dilewati')
                OutlinedButton.icon(
                  onPressed: online ? () => unawaited(_skip(context)) : null,
                  icon: const Icon(Icons.skip_next_outlined, size: 18),
                  label: Text(
                    context.uiText('Lewati review UI', 'Skip the UI review'),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _skip(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(context.uiText('Lewati review UI?', 'Skip the UI review?')),
        content: Text(
          context.uiText(
            'Untuk proyek tanpa layar (CLI, backend). Issue dibuat tanpa desain.',
            'For projects without screens (CLI, backend). Issues are made without a design.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: Text(context.uiText('Batal', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: Text(context.uiText('Lewati', 'Skip')),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    await runPipelineAction(
      context,
      PipelineCaps.review,
      PipelineAction('pipeline_review_skip', {
        'name': widget.name,
        'stage': 'ui',
      }, key: 'skip:ui'),
      label: context.uiText('Lewati review UI', 'Skip the UI review'),
      success: context.uiText('Review UI dilewati.', 'UI review skipped.'),
    );
  }
}

class _ScreenThumb extends StatelessWidget {
  const _ScreenThumb({required this.screen, required this.image});
  final UiScreen screen;
  final Future<Uint8List?>? image;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ratio = screen.width > 0 && screen.height > 0
        ? screen.width / screen.height
        : 390 / 844;
    Widget placeholder() => Container(
      color: scheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(Icons.phone_iphone, color: scheme.onSurfaceVariant),
    );
    return SizedBox(
      width: 200 * ratio,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: image == null
                    ? placeholder()
                    : FutureBuilder<Uint8List?>(
                        future: image,
                        builder: (context, snap) {
                          final bytes = snap.data;
                          if (bytes == null) return placeholder();
                          return GestureDetector(
                            onTap: () => _full(context, bytes),
                            child: Image.memory(
                              bytes,
                              fit: BoxFit.cover,
                              width: double.infinity,
                            ),
                          );
                        },
                      ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            screen.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5),
          ),
        ],
      ),
    );
  }

  void _full(BuildContext context, Uint8List bytes) => unawaited(
    Navigator.of(context).push<void>(
      AppRoutes.pipelinePreview(
        (_) => Scaffold(
          appBar: AppBar(title: Text(screen.name)),
          body: InteractiveViewer(
            maxScale: 5,
            child: Center(child: Image.memory(bytes)),
          ),
        ),
      ),
    ),
  );
}
