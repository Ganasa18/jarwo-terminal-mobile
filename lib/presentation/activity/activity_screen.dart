import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_state.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/components/label/section_label.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_permission.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/main_header.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/session_tile.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// How many rows Activity shows under "Needs attention"; the tab badge.
int attentionCount(TerminalState terminal, PipelineState pipeline, int now) =>
    terminal.permissions.where((p) => !p.expiredAt(now)).length +
    terminal.sessions
        .where(
          (s) =>
              s.alive &&
              s.status == 'ask' &&
              terminal.permissionFor(s.id) == null,
        )
        .length +
    pipeline.questions.length +
    pipeline.blueprints
        .map(
          (b) =>
              reviewStages.where((s) => b.status(s) == 'seri').length +
              (b.cardsBlocked > 0 ? 1 : 0),
        )
        .fold(0, (a, b) => a + b);

/// One feed across sessions and Pipeline: what needs the owner first,
/// then what finished. Every row opens its session, review or task.
@RoutePage()
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final terminal = context.watch<TerminalCubit>().state;
    final pipeline = context.watch<PipelineCubit>().state;
    final now = DateTime.now().millisecondsSinceEpoch;
    final attention = _attention(context, terminal, pipeline, now);
    final earlier = [
      for (final s in terminal.sessions)
        if (terminal.isFinished(s) && s.lastMs > 0) s,
    ]..sort((a, b) => b.lastMs.compareTo(a.lastMs));
    return Scaffold(
      appBar: shellAppBar(
        context,
        title: context.uiText('Aktivitas', 'Activity'),
        subtitle:
            '${context.uiText('Semua workspace', 'All workspaces')} / '
            '${connectionText(context, terminal)}',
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
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            if (!terminal.connected &&
                terminal.phase != ConnectionPhase.unpaired)
              _Row(
                icon: Icons.wifi_off,
                color: Theme.of(context).colorScheme.error,
                title: context.uiText(
                  'Koneksi ke PC terputus',
                  'Lost the connection to your PC',
                ),
                detail: terminal.error == null
                    ? context.uiText(
                        'Agen di PC tetap berjalan. Data di bawah mungkin sudah berubah.',
                        'Agents on the PC keep running. The data below may be out of date.',
                      )
                    : uiErrorText(context, terminal.error!),
              ),
            SectionLabel(
              context.uiText('PERLU PERHATIAN', 'NEEDS ATTENTION'),
              trailing: attention.isEmpty ? null : '${attention.length}',
            ),
            if (attention.isEmpty)
              _Row(
                icon: Icons.check_circle_outline,
                color: AppColors.done,
                title: context.uiText(
                  'Tidak ada yang menunggu keputusanmu.',
                  'Nothing is waiting for you.',
                ),
              ),
            ...attention,
            if (earlier.isNotEmpty) ...[
              SectionLabel(context.uiText('SEBELUMNYA', 'EARLIER')),
              for (final s in earlier.take(15))
                _Row(
                  icon: s.alive
                      ? Icons.check_circle_outline
                      : Icons.stop_circle_outlined,
                  color: s.alive
                      ? AppColors.done
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                  title: s.projectName.isEmpty
                      ? terminal.sessionTitle(s, english: context.english)
                      : s.projectName,
                  detail: [
                    terminal.agent(s.agent)?.name ?? s.agent,
                    sessionStatusText(context, terminal, s),
                  ].where((v) => v.isNotEmpty).join(' · '),
                  time: agoText(context, s.lastMs),
                  onTap: () => context.openSession(s.id),
                ),
            ],
          ],
        ),
      ),
    );
  }

  /// Permission asks, questions in sessions, interviews, tied reviews and
  /// blocked tasks, most urgent first.
  List<Widget> _attention(
    BuildContext context,
    TerminalState terminal,
    PipelineState pipeline,
    int now,
  ) {
    final items = <Widget>[];
    for (final p in terminal.permissions) {
      if (p.expiredAt(now)) continue;
      final s = terminal.session(p.sessionId);
      items.add(_PermissionCard(permission: p, session: s, terminal: terminal));
    }
    for (final s in terminal.sessions) {
      if (!s.alive ||
          s.status != 'ask' ||
          terminal.permissionFor(s.id) != null) {
        continue;
      }
      items.add(
        _Row(
          icon: Icons.help_outline,
          color: AppColors.ask,
          title: s.projectName.isEmpty
              ? terminal.sessionTitle(s, english: context.english)
              : s.projectName,
          detail: [
            terminal.agent(s.agent)?.name ?? s.agent,
            if (s.detail.isEmpty)
              context.uiText('Menunggu jawaban', 'Waiting for a reply')
            else
              s.detail,
          ].where((v) => v.isNotEmpty).join(' · '),
          time: agoText(context, s.lastMs),
          onTap: () => context.openSession(s.id),
        ),
      );
    }
    for (final q in pipeline.questions) {
      items.add(
        _Row(
          icon: Icons.quiz_outlined,
          color: AppColors.ask,
          title: 'Interview ${q.blueprint}',
          detail: q.question,
          onTap: () => _openOver(
            context,
            q.blueprint,
            InterviewRoute(name: q.blueprint),
          ),
        ),
      );
    }
    for (final b in pipeline.blueprints) {
      for (final stage in reviewStages) {
        if (b.status(stage) != 'seri') continue;
        items.add(
          _Row(
            icon: Icons.how_to_vote_outlined,
            color: AppColors.ask,
            title: context.uiText(
              'Review ${stageLabel(context, stage)} · ${b.name}',
              '${stageLabel(context, stage)} review · ${b.name}',
            ),
            detail: context.uiText(
              'Suara reviewer seri. Keputusanmu menentukan.',
              'The reviewers are tied. Your decision settles it.',
            ),
            onTap: () => _openOver(
              context,
              b.name,
              ReviewRoute(name: b.name, stage: stage),
            ),
          ),
        );
      }
      if (b.cardsBlocked > 0) {
        items.add(
          _Row(
            icon: Icons.pause_circle_outline,
            color: AppColors.ask,
            title: context.uiText(
              '${b.cardsBlocked} tugas terblokir · ${b.name}',
              '${b.cardsBlocked} blocked tasks · ${b.name}',
            ),
            detail: context.uiText(
              'Agen berhenti dan menunggu arahan.',
              'An agent stopped and needs direction.',
            ),
            onTap: () {
              unawaited(context.read<PipelineCubit>().open(b.name));
              unawaited(context.router.push<void>(TasksRoute(name: b.name)));
            },
          ),
        );
      }
    }
    return items;
  }

  /// The blueprint overview first, so Back leads to its steps.
  static void _openOver(
    BuildContext context,
    String name,
    PageRouteInfo route,
  ) {
    context.openBlueprint(name);
    unawaited(context.router.push<void>(route));
  }
}

class _PermissionCard extends StatelessWidget {
  const _PermissionCard({
    required this.permission,
    required this.session,
    required this.terminal,
  });
  final AgentPermission permission;
  final TerminalSession? session;
  final TerminalState terminal;

  @override
  Widget build(BuildContext context) {
    final p = permission;
    final scheme = Theme.of(context).colorScheme;
    final agent = session == null
        ? ''
        : terminal.agent(session!.agent)?.name ?? session!.agent;
    final workspace = session?.projectName ?? '';
    final who = agent.isEmpty ? context.uiText('Agen', 'An agent') : agent;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.gpp_maybe_outlined, color: AppColors.ask),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    context.uiText('Minta izin', 'Permission requested'),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (session != null)
                  Text(
                    agoText(context, session!.lastMs),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              workspace.isEmpty
                  ? context.uiText(
                      '$who ingin memakai ${p.tool}.',
                      '$who wants to use ${p.tool}.',
                    )
                  : context.uiText(
                      '$who ingin memakai ${p.tool} di $workspace.',
                      '$who wants to use ${p.tool} in $workspace.',
                    ),
            ),
            if (p.command.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  p.command,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
                ),
              ),
            ],
            const SizedBox(height: 12),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              onPressed: () => unawaited(
                context.router.push<void>(
                  PermissionRoute(
                    sessionId: p.sessionId,
                    permissionId: p.permissionId,
                  ),
                ),
              ),
              child: Text(
                context.uiText('Tinjau permintaan', 'Review request'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.icon,
    required this.color,
    required this.title,
    this.detail = '',
    this.time = '',
    this.onTap,
  });
  final IconData icon;
  final Color color;
  final String title, detail, time;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (detail.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      detail,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (time.isNotEmpty) ...[
              const SizedBox(width: 8),
              Text(
                time,
                style: TextStyle(
                  fontSize: 12.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
