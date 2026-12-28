import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/task_state.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/qa_media.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// Written → reviewed → tested → done, and where the task is on that way.
class TaskStages extends StatelessWidget {
  const TaskStages({
    super.key,
    required this.name,
    required this.p,
    required this.card,
  });
  final String name;
  final PipelineSnapshot p;
  final PipelineCard card;

  bool get _reviewed =>
      card.reviewer.isNotEmpty ||
      card.findings.isNotEmpty ||
      card.revisions > 0 ||
      p.spent(card.id, 'review') > 0 ||
      p.spent(card.id, 'owner_review') > 0;
  bool get _tested =>
      card.recordings.isNotEmpty ||
      card.qaFails > 0 ||
      p.spent(card.id, 'qa') > 0;

  /// 0 written … 3 done; -1: not begun.
  int get _at => switch (card.status) {
    'dikerjakan' => 0,
    'review' => 1,
    'qa' => 2,
    'selesai' => 3,
    'terblokir' =>
      _tested
          ? 2
          : _reviewed
          ? 1
          : 0,
    _ => -1,
  };

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    final scheme = Theme.of(context).colorScheme;
    final c = card, at = _at;
    final terminal = context.watch<TerminalCubit>().state;
    final state = taskState(l, p, c, terminal);
    String told(String session, String role, [String more = '']) => [
      agentOf(terminal, session),
      more,
      _spent(l, p.spent(c.id, role)),
    ].where((v) => v.isNotEmpty).join(' · ');
    final skipped = l.text('Dilewati', 'Skipped');

    // What each says once it is behind the task, and whether it was done.
    final stages = <(String, String, bool, Widget?)>[
      (l.text('Ditulis', 'Written'), told(c.session, 'worker'), true, null),
      (
        l.text('Diperiksa', 'Reviewed'),
        _reviewed ? told(c.reviewer, 'review', _returned(l)) : skipped,
        _reviewed,
        null,
      ),
      (
        l.text('Diuji', 'Tested'),
        _tested
            ? told(
                c.tester,
                'qa',
                c.qaFails == 0
                    ? ''
                    : l.text('${c.qaFails}× gagal', 'failed ${c.qaFails}×'),
              )
            : c.qaWhy.isEmpty
            ? skipped
            : c.qaWhy,
        _tested,
        c.recordings.isEmpty ? null : _results(context),
      ),
      (l.text('Selesai', 'Done'), '', true, null),
    ];
    return Column(
      children: [
        for (final (i, (title, detail, happened, more)) in stages.indexed)
          if (i < at || at == 3)
            _Stage(
              icon: happened ? Icons.check_circle : Icons.remove_circle_outline,
              color: happened
                  ? AppColors.ink(context, AppColors.done)
                  : scheme.onSurfaceVariant,
              title: title,
              detail: detail,
              more: more,
              last: i == 3,
            )
          else if (i == at)
            _Stage(
              icon: state.icon,
              color: AppColors.ink(
                context,
                state.color ?? scheme.onSurfaceVariant,
              ),
              title: state.text.isEmpty ? state.detail : state.text,
              detail: state.text.isEmpty ? '' : state.detail,
              more: _canWatch(context) ? _live(context) : more,
            )
          else
            _Stage(
              icon: Icons.radio_button_unchecked,
              color: scheme.onSurfaceVariant,
              title: title,
              // A task that was not begun says what it waits for.
              detail: at < 0 && i == 0 ? state.detail : '',
              later: true,
              last: i == 3,
            ),
      ],
    );
  }

  String _returned(InterfaceLanguage l) => card.revisions > 0
      ? l.text(
          '${card.revisions}× dikembalikan',
          'sent back ${card.revisions}×',
        )
      : card.findings.isEmpty && card.reviewer.isNotEmpty
      ? l.text('tidak ada temuan', 'no findings')
      : '';

  Widget _results(BuildContext context) => TextButton(
    style: TextButton.styleFrom(padding: EdgeInsets.zero),
    onPressed: () => unawaited(
      context.router.push<void>(CardTestRoute(name: name, id: card.id)),
    ),
    child: Text(context.uiText('Lihat hasil uji', 'View test results')),
  );

  bool _canWatch(BuildContext context) {
    final pipeline = context.watch<PipelineCubit>().state;
    return card.inQa &&
        card.tester.isNotEmpty &&
        pipeline.online &&
        pipeline.capabilities.contains('pipeline_qa_media_v1');
  }

  Widget _live(BuildContext context) {
    final root = context.read<PipelineCubit>().state.root;
    final client = context.read<TerminalCubit>();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: BoxCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            QaMedia(
              key: ValueKey((root, name, card.id, card.tester)),
              live: true,
              square: true,
              times: const [],
              fetch: (_) => client.request('pipeline_qa_media', {
                'root': root,
                'name': name,
                'card': card.id,
                'kind': 'screen',
                'tester': card.tester,
                'offset': 0,
              }),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: TextButton(
                  onPressed: () => unawaited(
                    context.router.push<void>(
                      CardTestRoute(name: name, id: card.id),
                    ),
                  ),
                  child: Text(context.uiText('Pantau di QA', 'Watch in QA')),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// "18 menit", "1 jam 5 menit"; nothing for less than a minute.
  static String _spent(InterfaceLanguage l, int ms) {
    final minutes = ms ~/ 60000;
    if (minutes < 1) return '';
    final m = minutes % 60, h = minutes ~/ 60;
    final under = l.text('$m menit', m == 1 ? '1 minute' : '$m minutes');
    if (h == 0) return under;
    final over = l.text('$h jam', h == 1 ? '1 hour' : '$h hours');
    return m == 0 ? over : '$over $under';
  }
}

class _Stage extends StatelessWidget {
  const _Stage({
    required this.icon,
    required this.color,
    required this.title,
    required this.detail,
    this.more,
    this.last = false,
    this.later = false,
  });
  final IconData icon;
  final Color color;
  final String title, detail;
  final Widget? more;
  final bool last, later;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      children: [
        if (!last)
          Positioned(
            left: 11,
            top: 28,
            bottom: 4,
            child: Container(width: 2, color: scheme.outlineVariant),
          ),
        Padding(
          padding: EdgeInsets.only(bottom: last ? 0 : 20),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 24, color: color),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 1),
                    Text(
                      title,
                      style: later
                          ? rowTitle.copyWith(color: scheme.onSurfaceVariant)
                          : rowTitle,
                    ),
                    if (detail.isNotEmpty)
                      Text(detail, style: rowDetail(context)),
                    ?more,
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
