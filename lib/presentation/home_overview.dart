import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/pipeline_cubit.dart';
import '../bloc/terminal_cubit.dart';
import '../domain/pipeline.dart';
import '../l10n/interface_language.dart';
import '../theme/terminal_theme.dart';
import 'pair_page.dart';
import 'pipeline/blueprint_list.dart';
import 'pipeline/interview_page.dart';
import 'pipeline/pipeline_ui.dart';
import 'pipeline/review_page.dart';
import 'session_page.dart';
import 'widgets.dart';

/// "Beranda": what needs the owner across sessions and Pipeline, before
/// the full lists. Opening the app no longer drops into every session.
class HomeOverview extends StatelessWidget {
  const HomeOverview({
    super.key,
    required this.onTab,
    required this.onToggleTheme,
    this.languageButton,
  });

  /// Switches the shell to Sesi (1) or Pipeline (2).
  final ValueChanged<int> onTab;
  final VoidCallback onToggleTheme;
  final Widget? languageButton;

  @override
  Widget build(BuildContext context) {
    final terminal = context.watch<TerminalCubit>().state;
    final pipeline = context.watch<PipelineCubit>().state;
    final asking = terminal.sessions
        .where((s) => s.alive && s.status == 'ask')
        .toList();
    final active = terminal.sessions
        .where((s) => !terminal.isFinished(s))
        .length;
    final waiting = _decisions(context, terminal, pipeline, asking);
    final recent = [...terminal.sessions]
      ..sort((a, b) => b.lastMs.compareTo(a.lastMs));
    final runningBlueprints = pipeline.blueprints.where((b) => b.active).length;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            Image.asset('assets/brand/jarwo.png', width: 28, height: 28),
            const SizedBox(width: 10),
            const Flexible(
              child: Text(
                'Jarwo Terminal',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 20),
              ),
            ),
          ],
        ),
        actions: [
          ?languageButton,
          IconButton(
            onPressed: onToggleTheme,
            tooltip: context.uiText('Ganti tema', 'Change theme'),
            icon: const Icon(Icons.brightness_6_outlined),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          final client = context.read<TerminalCubit>();
          if (terminal.connected) {
            client.refresh();
            await context.read<PipelineCubit>().loadList();
          } else {
            await client.retryNow();
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            _PcStatus(terminal: terminal, active: active),
            if (terminal.phase != ConnectionPhase.unpaired ||
                pipeline.demo) ...[
              SectionLabel(
                context.uiText('PERLU KEPUTUSAN', 'NEEDS YOU'),
                trailing: waiting.isEmpty ? null : '${waiting.length}',
              ),
              if (waiting.isEmpty)
                Panel(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        color: JarwoColors.done,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          context.uiText(
                            'Tidak ada yang menunggu keputusanmu.',
                            'Nothing is waiting for you.',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              for (final item in waiting)
                Padding(padding: const EdgeInsets.only(bottom: 8), child: item),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: _Tile(
                      icon: Icons.terminal,
                      title: context.uiText('Sesi', 'Sessions'),
                      value: '$active',
                      detail: context.uiText('berjalan', 'active'),
                      onTap: () => onTab(1),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Tile(
                      icon: Icons.account_tree_outlined,
                      title: 'Pipeline',
                      value: '${pipeline.blueprints.length}',
                      detail: context.uiText(
                        'blueprint · $runningBlueprints berjalan',
                        'blueprints · $runningBlueprints active',
                      ),
                      onTap: () => onTab(2),
                    ),
                  ),
                ],
              ),
              if (recent.isNotEmpty) ...[
                SectionLabel(
                  context.uiText('AKTIVITAS TERAKHIR', 'RECENT ACTIVITY'),
                ),
                Panel(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      for (final (i, s) in recent.take(4).indexed) ...[
                        if (i > 0) const Divider(height: 1),
                        ListTile(
                          leading: AgentBadge(
                            profile: terminal.agent(s.agent),
                            id: s.agent,
                          ),
                          title: Text(
                            s.title.isEmpty ? s.id : s.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            [
                              if (s.detail.isNotEmpty) s.detail,
                              agoText(context, s.lastMs),
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: StatusDot(s.status),
                          onTap: () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => SessionPage(id: s.id),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  /// Interview questions, tied reviews, permission asks and questions in
  /// sessions, most urgent first.
  List<Widget> _decisions(
    BuildContext context,
    TerminalState terminal,
    PipelineState pipeline,
    List<TerminalSession> asking,
  ) {
    final items = <Widget>[];
    for (final q in pipeline.questions) {
      items.add(
        _Decision(
          icon: Icons.quiz_outlined,
          title: context.uiText(
            'Interview ${q.blueprint}',
            'Interview ${q.blueprint}',
          ),
          body: q.question,
          action: context.uiText('Jawab', 'Answer'),
          onTap: () =>
              _openOver(context, q.blueprint, InterviewPage(name: q.blueprint)),
        ),
      );
    }
    for (final b in pipeline.blueprints) {
      for (final stage in reviewStages) {
        if (b.status(stage) != 'seri') continue;
        items.add(
          _Decision(
            icon: Icons.how_to_vote_outlined,
            title: context.uiText(
              'Review ${stageLabel(context, stage)} · ${b.name}',
              '${stageLabel(context, stage)} review · ${b.name}',
            ),
            body: context.uiText(
              'Suara reviewer seri. Keputusanmu menentukan.',
              'The reviewers are tied. Your decision settles it.',
            ),
            action: context.uiText('Buka review', 'Open review'),
            onTap: () => _openOver(
              context,
              b.name,
              ReviewPage(name: b.name, stage: stage),
            ),
          ),
        );
      }
      if (b.cardsBlocked > 0) {
        items.add(
          _Decision(
            icon: Icons.block,
            title: context.uiText(
              '${b.cardsBlocked} tugas terblokir · ${b.name}',
              '${b.cardsBlocked} blocked tasks · ${b.name}',
            ),
            body: context.uiText(
              'Agen berhenti dan menunggu arahan.',
              'An agent stopped and needs direction.',
            ),
            action: context.uiText('Lihat', 'View'),
            onTap: () => openBlueprint(context, b.name),
          ),
        );
      }
    }
    for (final p in terminal.permissions) {
      final s = terminal.session(p.sessionId);
      items.add(
        _Decision(
          icon: Icons.shield_outlined,
          title:
              s?.title ??
              context.uiText('Agen minta izin', 'Agent asks permission'),
          body: p.command.isEmpty ? p.tool : p.command,
          action: context.uiText('Tinjau', 'Review'),
          onTap: () => _session(context, p.sessionId),
        ),
      );
    }
    for (final s in asking) {
      if (terminal.permissionFor(s.id) != null) continue;
      items.add(
        _Decision(
          icon: Icons.chat_bubble_outline,
          title: s.title.isEmpty ? s.id : s.title,
          body: s.detail.isEmpty
              ? context.uiText('Menunggu jawaban', 'Waiting for a reply')
              : s.detail,
          action: context.uiText('Balas', 'Reply'),
          onTap: () => _session(context, s.id),
        ),
      );
    }
    return items;
  }

  static void _session(BuildContext context, String id) => unawaited(
    Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => SessionPage(id: id))),
  );

  /// The blueprint overview first, so Back leads to its steps.
  static void _openOver(BuildContext context, String name, Widget page) {
    openBlueprint(context, name);
    unawaited(
      Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => page)),
    );
  }
}

class _PcStatus extends StatelessWidget {
  const _PcStatus({required this.terminal, required this.active});
  final TerminalState terminal;
  final int active;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final unpaired = terminal.phase == ConnectionPhase.unpaired;
    final color = terminal.connected
        ? JarwoColors.done
        : unpaired
        ? scheme.onSurfaceVariant
        : JarwoColors.ask;
    return Panel(
      onTap: unpaired
          ? () => Navigator.of(
              context,
            ).push<void>(MaterialPageRoute(builder: (_) => const PairPage()))
          : terminal.connected
          ? null
          : () => unawaited(context.read<TerminalCubit>().retryNow()),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              unpaired ? Icons.qr_code_scanner : Icons.computer,
              color: color,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  unpaired
                      ? context.uiText('Pasangkan PC Anda', 'Pair your PC')
                      : terminal.pc.isEmpty
                      ? 'PC'
                      : terminal.pc,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                Text(
                  unpaired
                      ? context.uiText(
                          'Pindai kode QR di Jarwo Terminal',
                          'Scan the QR code in Jarwo Terminal',
                        )
                      : terminal.connected
                      ? context.uiText(
                          'Tersambung · $active sesi berjalan',
                          'Connected · $active active sessions',
                        )
                      : context.uiText(
                          'Terputus · ketuk untuk menyambungkan ulang',
                          'Disconnected · tap to reconnect',
                        ),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color),
          ),
        ],
      ),
    );
  }
}

class _Decision extends StatelessWidget {
  const _Decision({
    required this.icon,
    required this.title,
    required this.body,
    required this.action,
    required this.onTap,
  });
  final IconData icon;
  final String title, body, action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Panel(
    accent: JarwoColors.ask,
    padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
    onTap: onTap,
    child: Row(
      children: [
        Icon(icon, color: JarwoColors.ask),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w700),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                body,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13),
              ),
            ],
          ),
        ),
        TextButton(onPressed: onTap, child: Text(action)),
      ],
    ),
  );
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.value,
    required this.detail,
    required this.onTap,
  });
  final IconData icon;
  final String title, value, detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Panel(
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                title,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            const Icon(Icons.chevron_right, size: 18),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          value,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
        ),
        Text(
          detail,
          style: TextStyle(
            fontSize: 12,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );
}
