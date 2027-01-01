import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/road_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/task_asks.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/task_sheets.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/task_stages.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/task_state.dart';
import 'package:jarwo_terminal_mobile/routing/app_navigation.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';
import 'package:jarwo_terminal_mobile/theme/app_text.dart';

const _body = AppText.body;
const _head = AppText.heading;

/// One task: how far it is, when it counts as done, and the agent that works
/// on it. What is needed less often is in the menu.
@RoutePage()
class TaskScreen extends StatelessWidget {
  const TaskScreen({super.key, required this.name, required this.id});
  final String name, id;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PipelineCubit>().state;
    final p = state.openName == name ? state.snapshot : null;
    final c = p?.card(id);
    if (p == null || c == null) {
      return Scaffold(
        appBar: AppBar(title: Text(id)),
        body: Center(
          child: p == null
              ? const CircularProgressIndicator()
              : Text(
                  context.uiText(
                    'Tugas ini sudah tidak ada.',
                    'This task is gone.',
                  ),
                ),
        ),
      );
    }
    final l = context.interfaceLanguage;
    // With a road the story is there, and this page is what the task asks for.
    final road = roadOf(context, state.root, name, id) != null;
    final terminal = context.watch<TerminalCubit>().state;
    final sessions = [
      for (final (session, label) in [
        (c.session, l.text('Chat penulis', 'Writer chat')),
        (c.reviewer, l.text('Chat pemeriksa', 'Reviewer chat')),
        (c.tester, l.text('Chat penguji', 'Tester chat')),
      ])
        if (session.isNotEmpty && terminal.session(session) != null)
          (session, label),
    ];
    final now = sessionOf(c);
    final chat = sessions.any((s) => s.$1 == now)
        ? now
        : sessions.firstOrNull?.$1;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TwoLineTitle(c.id, name),
        actions: [
          PopupMenuButton<VoidCallback>(
            tooltip: l.text('Pilihan lain', 'More options'),
            onSelected: (run) => run(),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: () =>
                    unawaited(showMoveTask(context, name: name, id: id)),
                child: Text(l.text('Pindahkan', 'Move')),
              ),
              if (terminal.capabilities.contains('files') &&
                  sessions.any((s) => s.$1 == c.session))
                PopupMenuItem(
                  value: () => unawaited(
                    context.router.push<void>(
                      ChangesRoute(sessionId: c.session),
                    ),
                  ),
                  child: Text(l.text('File berubah', 'Changed files')),
                ),
              for (final (session, label) in sessions)
                if (session != chat)
                  PopupMenuItem(
                    value: () => context.openSession(session),
                    child: Text(label),
                  ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: context.read<PipelineCubit>().refreshOpen,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          children: [
            Text(c.title, style: AppText.title),
            if (road)
              TaskAsks(p, c)
            else ...[
              const SizedBox(height: 18),
              TaskStages(name: name, p: p, card: c),
              ..._about(context, p, c),
            ],
          ],
        ),
      ),
      bottomNavigationBar: chat == null
          ? null
          : StickyBar(
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                  ),
                  onPressed: () => context.openSession(chat),
                  icon: const Icon(Icons.chat_bubble_outline, size: 20),
                  label: Text(l.text('Buka chat agen', 'Open the agent chat')),
                ),
              ],
            ),
    );
  }

  List<Widget> _about(
    BuildContext context,
    PipelineSnapshot p,
    PipelineCard c,
  ) {
    final l = context.interfaceLanguage;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final done = AppColors.ink(context, AppColors.done);
    Widget line(Widget mark, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 24, height: 21, child: Center(child: mark)),
          const SizedBox(width: 14),
          Expanded(child: Text(text, style: _body)),
        ],
      ),
    );
    final dot = Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(color: muted, shape: BoxShape.circle),
    );
    return [
      if (c.findings.isNotEmpty && c.status != 'selesai') ...[
        _title(l.text('Temuan pemeriksa', 'What the reviewer found')),
        Text(c.findings, style: _body),
      ],
      if (c.criteria.isNotEmpty) ...[
        _title(l.text('Syarat selesai', 'Done when')),
        for (final k in c.criteria) line(dot, k),
      ],
      if (c.deps.isNotEmpty) ...[
        _title(l.text('Dikerjakan setelah', 'Comes after')),
        for (final d in c.deps)
          line(
            p.card(d)?.status == 'selesai'
                ? Icon(Icons.check, size: 20, color: done)
                : Icon(Icons.schedule, size: 20, color: muted),
            p.card(d)?.title ?? d,
          ),
      ],
      _title(l.text('Penjelasan', 'Description')),
      // One line in the bar may not be the whole title.
      Text([c.title, if (c.body.isNotEmpty) c.body].join('\n\n'), style: _body),
      const SizedBox(height: 6),
      Text(
        [
          l.text('Prioritas ${c.priority}', 'Priority ${c.priority}'),
          if (c.estimate.isNotEmpty)
            l.text('Perkiraan ${c.estimate}', 'Estimate ${c.estimate}'),
        ].join(' · '),
        style: AppText.sub(context),
      ),
      if (c.notes.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: ExpansionTile(
            tilePadding: EdgeInsets.zero,
            shape: const Border(),
            title: Text(l.text('Riwayat', 'History'), style: _head),
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final note in c.notes.reversed)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(note, style: _body.copyWith(color: muted)),
                ),
            ],
          ),
        ),
    ];
  }

  static Widget _title(String text) => Padding(
    padding: const EdgeInsets.only(top: 28, bottom: 6),
    child: Text(text, style: _head),
  );
}
