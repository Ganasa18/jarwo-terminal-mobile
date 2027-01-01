import 'dart:async';

import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/road.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

const _body = TextStyle(fontSize: 15.5, height: 1.45);

/// What a task asks for now: the words of the issue generator, with what its
/// revisions changed.
class TaskAsks extends StatelessWidget {
  const TaskAsks(this.p, this.c, {super.key});
  final PipelineSnapshot p;
  final PipelineCard c;

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final done = AppColors.ink(context, AppColors.done);
    final gone = {for (final a in c.asked) ...a.replaces};
    final mine = c.asked.where((a) => a.mine);
    final found = c.asked.where((a) => !a.mine);
    final last = c.asked.fold(0, (n, a) => a.round > n ? a.round : n);
    final met = c.status == 'selesai' && c.allMet;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (last > 0) ...[
          const SizedBox(height: 4),
          Text(
            l.text(
              'Berubah sampai revisi $last',
              'Changed up to revision $last',
            ),
            style: rowDetail(context).copyWith(fontSize: 14.5),
          ),
        ],
        if (c.body.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(c.body, style: _body),
        ],
        if (c.criteria.isNotEmpty || mine.isNotEmpty) ...[
          _title(l.text('Kriteria', 'Criteria')),
          for (final (i, k) in c.criteria.indexed)
            if (!gone.contains(i)) _line(context, k, met: met),
          for (final a in mine)
            _line(
              context,
              a.words,
              met: met,
              old: [
                for (final i in a.replaces)
                  if (i < c.criteria.length) c.criteria[i],
              ],
              why: a.replaces.isEmpty
                  ? l.text(
                      'Ditambah kamu di revisi ${a.round}',
                      'Added by you in revision ${a.round}',
                    )
                  : l.text(
                      'Diubah kamu di revisi ${a.round}',
                      'Changed by you in revision ${a.round}',
                    ),
            ),
        ],
        if (found.isNotEmpty) ...[
          _title(l.text('Diperbaiki saat revisi', 'Fixed in revisions')),
          for (final a in found)
            _line(context, a.words, icon: Icons.build_outlined, why: _by(l, a)),
        ],
        if (c.deps.isNotEmpty) ...[
          _title(l.text('Dikerjakan setelah', 'Comes after')),
          for (final d in c.deps)
            _line(
              context,
              p.card(d)?.title ?? d,
              icon: p.card(d)?.status == 'selesai'
                  ? Icons.check
                  : Icons.schedule,
              color: p.card(d)?.status == 'selesai' ? done : null,
            ),
        ],
        const SizedBox(height: 16),
        Text(
          [
            l.text('Prioritas ${c.priority}', 'Priority ${c.priority}'),
            if (c.estimate.isNotEmpty)
              l.text('perkiraan ${c.estimate}', 'estimate ${c.estimate}'),
          ].join(', '),
          style: rowDetail(context),
        ),
        if (last > 0) ...[
          const SizedBox(height: 16),
          const Divider(height: 1),
          InkWell(
            onTap: () => unawaited(_first(context)),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 15),
              child: Row(
                children: [
                  Icon(Icons.history, size: 21, color: muted),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Text(
                      l.text(
                        'Isi awal dari generator',
                        'As the generator wrote it',
                      ),
                      style: const TextStyle(fontSize: 15.5),
                    ),
                  ),
                  Icon(Icons.chevron_right, size: 22, color: muted),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
        ],
      ],
    );
  }

  static String _by(InterfaceLanguage l, CardAsk a) => a.by == 'qa'
      ? l.text('Dari QA di revisi ${a.round}', 'From QA in revision ${a.round}')
      : l.text(
          'Dari reviewer di revisi ${a.round}',
          'From the reviewer in revision ${a.round}',
        );

  static Widget _title(String text) => Padding(
    padding: const EdgeInsets.only(top: 26, bottom: 4),
    child: Text(
      text,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
  );

  Widget _line(
    BuildContext context,
    String text, {
    bool met = false,
    List<String> old = const [],
    String why = '',
    IconData? icon,
    Color? color,
  }) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              icon ??
                  (met
                      ? Icons.check_circle_outline
                      : Icons.radio_button_unchecked),
              size: 21,
              color: met
                  ? AppColors.ink(context, AppColors.done)
                  : color ?? muted,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(text, style: _body),
                for (final o in old)
                  Text(
                    o,
                    style: _body.copyWith(
                      color: muted,
                      decoration: TextDecoration.lineThrough,
                      decorationColor: muted,
                    ),
                  ),
                if (why.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      why,
                      style: rowDetail(
                        context,
                      ).copyWith(color: AppColors.ink(context, AppColors.busy)),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _first(BuildContext context) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * .8,
    ),
    builder: (sheet) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        children: [
          Text(
            context.uiText(
              'Isi awal dari generator',
              'As the generator wrote it',
            ),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          if (c.body.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(c.body, style: _body),
          ],
          const SizedBox(height: 8),
          for (final k in c.criteria) _line(context, k),
        ],
      ),
    ),
  );
}
