import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_card.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/run_agents.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_item.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_menu.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_row.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_scope.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// The lanes of the board on the PC, in its order.
const _lanes = [
  'backlog',
  'dikerjakan',
  'review',
  'qa',
  'selesai',
  'terblokir',
];

/// The board on a phone: its lanes one under the other, each folds.
class TasksView extends StatefulWidget {
  const TasksView(this.scope, {super.key});
  final WorkScope scope;

  @override
  State<TasksView> createState() => _TasksViewState();
}

class _TasksViewState extends State<TasksView> {
  /// What is worked on or waits for the owner comes first.
  final _folded = {'backlog', 'selesai'};

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    final scope = widget.scope, pipeline = widget.scope.pipeline;
    final lanes = {for (final lane in _lanes) lane: <WorkItem>[]};
    // The PC names what a task waits for by title; the rows show codes.
    final codes = <(String, String, String), String>{};
    for (final (root, b) in blueprintsOf(pipeline)) {
      for (final c in b.cards ?? const <WorkCard>[]) {
        codes[(root, b.name, c.title)] = c.id;
      }
      for (final item in cardItems(l, root, b)) {
        if (scope.shows(root, item.sessions)) {
          lanes[item.card!.status]?.add(item);
        }
      }
    }
    for (final MapEntry(:key, :value) in lanes.entries) {
      // The backlog keeps the order of the plan.
      if (key != 'backlog') value.sort((a, b) => b.at.compareTo(a.at));
    }
    final empty = lanes.values.every((v) => v.isEmpty);
    final rows = <Widget Function()>[
      () => const PipelineNotices(),
      if (boardsOf(scope) case final boards when boards.isNotEmpty)
        () => _Agents(scope, boards),
      if (empty)
        () => _nothing(context)
      else
        for (final lane in _lanes) ...[
          () => _lane(context, lane, lanes[lane]!.length),
          () => const Divider(height: 1),
          if (!_folded.contains(lane))
            for (final item in lanes[lane]!)
              () =>
                  _task(context, item, codes, last: item == lanes[lane]!.last),
        ],
    ];
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: rows.length,
      itemBuilder: (_, i) => rows[i](),
    );
  }

  Widget _lane(BuildContext context, String lane, int count) {
    final scheme = Theme.of(context).colorScheme;
    final folded = _folded.contains(lane);
    return Semantics(
      button: count > 0,
      expanded: count > 0 ? !folded : null,
      child: InkWell(
        onTap: count == 0
            ? null
            : () => setState(
                () => folded ? _folded.remove(lane) : _folded.add(lane),
              ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 13, 16, 13),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  cardStatusLabel(context, lane),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 15.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 22,
                child: count == 0
                    ? null
                    : Icon(
                        folded ? Icons.expand_more : Icons.expand_less,
                        size: 22,
                        color: scheme.onSurfaceVariant,
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _task(
    BuildContext context,
    WorkItem item,
    Map<(String, String, String), String> codes, {
    required bool last,
  }) {
    final l = context.interfaceLanguage;
    final scheme = Theme.of(context).colorScheme;
    final c = item.card!, road = item.road;
    final merged = road != null && road.merged;
    final minutes = widget.scope.terminal.session(c.session)?.minutes ?? 0;
    final after = [
      for (final title in road?.after ?? c.after)
        codes[(item.root, item.blueprint, title)] ?? title,
    ].join(', ');
    // A shape for every state, so it is never the colour alone.
    final (icon, tone) = switch (c.status) {
      'dikerjakan' => (Icons.play_circle_outline, AppColors.busy),
      'review' => (Icons.visibility_outlined, AppColors.ask),
      'qa' => (Icons.science_outlined, AppColors.ask),
      'selesai' => (Icons.check_circle_outline, AppColors.done),
      'terblokir' => (Icons.error_outline, null),
      _ when after.isNotEmpty => (Icons.schedule, null),
      _ => (Icons.radio_button_unchecked, null),
    };
    final note = switch (c.status) {
      _ when c.forOwner => l.text('Butuh kamu', 'Needs you'),
      'backlog' when after.isEmpty => l.text(
        'Siap dikerjakan',
        'Ready to start',
      ),
      'backlog' => l.text('Menunggu $after', 'Waits for $after'),
      'dikerjakan' => [
        switch (road?.round ?? c.revisions) {
          0 => 'Worker',
          final n => l.text('Revisi $n', 'Changes $n'),
        },
        if (minutes > 0) l.text('$minutes menit', '$minutes min'),
      ].join(', '),
      'selesai' => whenText(context, item.at),
      _ => item.state,
    };
    final small = rowDetail(context).copyWith(fontSize: 14);
    return WorkRow(
      item,
      key: ValueKey(item.key),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: tone != null
                      ? AppColors.ink(context, tone)
                      : c.blocked
                      ? scheme.error
                      : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        item.title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: rowTitle,
                      ),
                      const SizedBox(height: 3),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: merged
                                  ? l.text(
                                      '${road.cards.length} issue',
                                      '${road.cards.length} issues',
                                    )
                                  : c.id,
                              style: merged
                                  ? small
                                  : small.copyWith(
                                      fontFamily: 'monospace',
                                      fontSize: 12.5,
                                    ),
                            ),
                            TextSpan(
                              text: '   $note',
                              style: small.copyWith(
                                color: c.forOwner
                                    ? AppColors.ink(context, AppColors.ask)
                                    : null,
                              ),
                            ),
                          ],
                        ),
                        style: small,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // The last one closes its lane.
          Divider(height: 1, indent: last ? 0 : 56),
        ],
      ),
    );
  }

  Widget _nothing(BuildContext context) {
    final l = context.interfaceLanguage;
    final scope = widget.scope, pipeline = widget.scope.pipeline;
    if (!scope.terminal.connected && !pipeline.demo) {
      return _say(
        l.text(
          'Tugas muncul setelah PC tersambung.',
          'Tasks appear once your PC is connected.',
        ),
        Icons.checklist,
      );
    }
    // The notice above says it already.
    if (!pipeline.can(PipelineCaps.read)) return const SizedBox.shrink();
    if (!pipeline.can(PipelineCaps.inbox)) {
      return _say(
        l.text(
          'Perbarui Jarwo Terminal di PC untuk melihat tugas di sini.',
          'Update Jarwo Terminal on the PC to see its tasks here.',
        ),
        Icons.update,
      );
    }
    if (pipeline.listLoading) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return _say(
      l.text('Belum ada tugas.', 'No tasks yet.'),
      Icons.view_kanban_outlined,
    );
  }

  Widget _say(String text, IconData icon) => Padding(
    padding: const EdgeInsets.only(top: 40),
    child: EmptyMessage(text, icon: icon),
  );
}

/// Whether the agents run, how far they are, and one tap to change it.
class _Agents extends StatelessWidget {
  const _Agents(this.scope, this.boards);
  final WorkScope scope;
  final List<Board> boards;

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    final running = boards.where((b) => b.$2.running).toList();
    final idle = boards.where((b) => !b.$2.finished).toList();
    final done = boards.fold(0, (n, b) => n + b.$2.cardsDone);
    final all = boards.fold(0, (n, b) => n + b.$2.cardsTotal);
    final on = running.isEmpty ? idle : running;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      running.isNotEmpty
                          ? l.text('Berjalan', 'Running')
                          : idle.isEmpty
                          ? l.text('Selesai', 'Done')
                          : l.text('Berhenti', 'Stopped'),
                      style: rowTitle.copyWith(
                        color: running.isEmpty
                            ? null
                            : AppColors.ink(context, AppColors.busy),
                      ),
                    ),
                    Text(
                      l.text('$done dari $all selesai', '$done of $all done'),
                      style: rowDetail(context).copyWith(fontSize: 14),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (on.isNotEmpty)
                RunButton(
                  running: running.isNotEmpty,
                  on: [for (final b in on) (b.$1, b.$2.name)],
                  pick: (context) async {
                    final b = await pickBoard(context, scope, on);
                    return b == null ? null : (b.$1, b.$2.name);
                  },
                ),
            ],
          ),
        ),
        const Divider(height: 1, indent: 16, endIndent: 16),
      ],
    );
  }
}
