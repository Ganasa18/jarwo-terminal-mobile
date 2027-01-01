import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/road.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_card.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_permission.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/road/road_view.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/road/road_words.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/permission_details.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_item.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// A line at the end of a page that leads to more.
typedef WorkLink = (IconData icon, String name, VoidCallback open);

/// The page of an item under its head: the result, the story, and the way to
/// the rest. It also flies with the head, so it only shows what it is given.
class WorkBody extends StatelessWidget {
  const WorkBody(this.item, {super.key, this.links = const []});
  final WorkItem item;
  final List<WorkLink> links;

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    final scheme = Theme.of(context).colorScheme;
    final c = item.card, p = item.permission, road = item.road;
    final stop = c != null && c.blocked
        ? c.steps.where((s) => s.what == 'blocked').lastOrNull?.note ?? ''
        : '';
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 0, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (p != null) ...[
            const SizedBox(height: 14),
            PermissionDetails(p),
            _Expires(p),
          ],
          if (road != null && road.stops.isNotEmpty) ...[
            const SizedBox(height: 11),
            RoadLine(item, road),
            ?_now(context, road),
          ],
          if (stop.isNotEmpty) ...[
            _title(l.text('Kenapa berhenti', 'Why it stopped')),
            Text(plainNote(stop), style: _text),
          ],
          if (c != null && c.result.isNotEmpty) ...[
            _title(l.text('Hasil', 'Result')),
            Text(plainNote(c.result), style: _text),
          ],
          if (road?.after ?? c?.after ?? const <String>[] case final after
              when after.isNotEmpty) ...[
            _title(l.text('Dikerjakan setelah', 'Comes after')),
            for (final title in after)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(title, style: _text),
              ),
          ],
          // The raw story, from a PC that does not send roads.
          if (road == null && c != null && c.steps.isNotEmpty) ...[
            _title(l.text('Riwayat', 'History')),
            for (final (i, _) in c.steps.indexed)
              _StepLine(c, i, key: ValueKey(i)),
          ],
          if (links.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final (icon, name, open) in links) ...[
              Divider(height: 1, color: scheme.outlineVariant),
              InkWell(
                onTap: open,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  child: Row(
                    children: [
                      Icon(icon, size: 21, color: scheme.onSurfaceVariant),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(fontSize: 15.5),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right,
                        size: 22,
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            Divider(height: 1, color: scheme.outlineVariant),
          ],
        ],
      ),
    );
  }

  /// What is being done right now, and by whom; null while nothing is.
  Widget? _now(BuildContext context, Road road) {
    final steps = road.here.steps.where((s) => s.state == RoadState.now);
    if (steps.isEmpty) return null;
    final l = context.interfaceLanguage, step = steps.first;
    final time = lasted(
      l,
      step.since == 0 ? 0 : DateTime.now().millisecondsSinceEpoch - step.since,
    );
    final under = road.here.key == 'work'
        ? ['Worker', if (time.isNotEmpty) time].join(', ')
        : stepText(l, step);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(l.text('Sekarang', 'Now')),
        Text(
          steps.length == 1
              ? stepName(l, step)
              : l.text(
                  'Memperbaiki ${steps.length} hal',
                  'Fixing ${steps.length} things',
                ),
          style: _text,
        ),
        Text(under, style: rowDetail(context).copyWith(fontSize: 14.5)),
      ],
    );
  }

  static const _text = TextStyle(fontSize: 15.5, height: 1.45);

  static Widget _title(String text) => Padding(
    padding: const EdgeInsets.only(top: 22, bottom: 10),
    child: Text(
      text,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
  );
}

/// The way into the pipeline of a task: where it is, and a bar per station.
class RoadLine extends StatelessWidget {
  const RoadLine(this.item, this.road, {super.key});
  final WorkItem item;
  final Road road;

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    final scheme = Theme.of(context).colorScheme;
    final rule = Divider(height: 1, color: scheme.outlineVariant);
    final state = road.finished
        ? RoadState.done
        : item.needsYou
        ? RoadState.stop
        : road.here.state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        rule,
        InkWell(
          onTap: () => unawaited(
            context.router.push<void>(
              RoadRoute(
                root: item.root,
                name: item.blueprint,
                id: road.cards.first,
              ),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 17),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('Pipeline', style: rowTitle),
                      const SizedBox(height: 2),
                      Text(
                        roadText(l, road),
                        style: rowDetail(context).copyWith(
                          fontSize: 14,
                          color: AppColors.ink(
                            context,
                            roadTone(context, state),
                          ),
                        ),
                      ),
                      const SizedBox(height: 13),
                      Row(
                        children: [
                          for (final (i, s) in road.stops.indexed) ...[
                            if (i > 0) const SizedBox(width: 5),
                            Expanded(
                              child: Container(
                                height: 5,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(3),
                                  color: switch (s.state) {
                                    RoadState.later =>
                                      scheme.surfaceContainerHighest,
                                    RoadState.done => AppColors.done,
                                    _ => roadTone(context, state),
                                  },
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Icon(
                  Icons.chevron_right,
                  size: 22,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
        rule,
      ],
    );
  }
}

/// Agents write notes in Markdown; a line of the story shows it plainly.
String plainNote(String note) => note
    .replaceAll(RegExp(r'^\s*(#{1,6}|[-*+])\s+', multiLine: true), '')
    .replaceAll(RegExp(r'\*\*|__|`'), '')
    .trim();

/// The first sentence of a note, for one line of the story.
String shortNote(String note) {
  final line = plainNote(
    note,
  ).split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).firstOrNull;
  if (line == null) return '';
  final sentence = RegExp(r'^.*?[.!?](?=\s|$)').stringMatch(line) ?? line;
  final short = sentence.length > 120
      ? '${sentence.substring(0, 118).trimRight()}…'
      : sentence;
  return short.endsWith('.') ? short.substring(0, short.length - 1) : short;
}

/// Who, what, when. A longer reason unfolds with a tap.
class _StepLine extends StatefulWidget {
  const _StepLine(this.card, this.at, {super.key});
  final WorkCard card;
  final int at;

  @override
  State<_StepLine> createState() => _StepLineState();
}

class _StepLineState extends State<_StepLine> {
  bool _whole = false;

  @override
  Widget build(BuildContext context) {
    final l = context.interfaceLanguage;
    final step = widget.card.steps[widget.at];
    final small = rowDetail(context).copyWith(fontSize: 14.5);
    final note = plainNote(step.note), short = shortNote(step.note);
    // A finished step's text is the result above.
    final reason = const ['changes', 'blocked'].contains(step.what);
    final folded = reason && note.length > short.length + 1;
    final text = !reason || short.isEmpty
        ? _what(context, step)
        : '${_what(context, step)}: ${_whole ? note : short}';
    final color = switch (step.what) {
      'changes' || 'blocked' || 'conflict' || 'tests_failed' => AppColors.ask,
      'agreed' || 'passed' || 'approved' => AppColors.done,
      _ => null,
    };
    return InkWell(
      onTap: folded ? () => setState(() => _whole = !_whole) : null,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: MediaQuery.textScalerOf(context).scale(76),
              child: Text(switch (step.who) {
                'worker' => 'Worker',
                'reviewer' => 'Reviewer',
                'qa' => 'QA',
                'owner' => l.text('Kamu', 'You'),
                _ => 'Jarwo',
              }, style: small),
            ),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 15.5,
                  height: 1.3,
                  color: color == null ? null : AppColors.ink(context, color),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Text(whenText(context, step.at), style: small),
          ],
        ),
      ),
    );
  }

  String _what(BuildContext context, WorkStep step) {
    final l = context.interfaceLanguage;
    return switch (step.what) {
      'done' =>
        widget.card.isRevision(widget.at)
            ? l.text('Revisi selesai', 'Changes finished')
            : l.text('Selesai', 'Finished'),
      'agreed' => l.text('Setuju', 'Agreed'),
      'passed' => l.text('Lulus', 'Passed'),
      'approved' => l.text('Disetujui', 'Approved'),
      'changes' when step.who == 'qa' => l.text('Tidak lulus', 'Failed'),
      'changes' => l.text('Revisi', 'Changes'),
      'blocked' => l.text('Terblokir', 'Blocked'),
      'conflict' => l.text(
        'Bentrok dengan tugas lain',
        'Conflicts with another task',
      ),
      'tests_failed' => l.text('Tes gagal', 'Tests failed'),
      'moved' => l.text(
        'Dipindahkan ke ${cardStatusLabel(context, step.note)}',
        'Moved to ${cardStatusLabel(context, step.note)}',
      ),
      _ => step.what,
    };
  }
}

/// How long the agent still waits for the answer.
class _Expires extends StatefulWidget {
  const _Expires(this.permission);
  final AgentPermission permission;

  @override
  State<_Expires> createState() => _ExpiresState();
}

class _ExpiresState extends State<_Expires> {
  late final _clock = Timer.periodic(const Duration(seconds: 1), (_) {
    if (mounted) setState(() {});
  });

  @override
  void initState() {
    super.initState();
    _clock;
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final left =
        ((widget.permission.deadlineMs -
                    DateTime.now().millisecondsSinceEpoch) /
                1000)
            .ceil()
            .clamp(0, 99999);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Text(
        left == 0
            ? context.uiText(
                'Permintaan sudah kedaluwarsa.',
                'The request expired.',
              )
            : context.uiText(
                'Berakhir dalam ${left ~/ 60} mnt ${left % 60} dtk',
                'Expires in ${left ~/ 60} min ${left % 60} sec',
              ),
        style: TextStyle(
          fontSize: 14.5,
          color: AppColors.ink(context, AppColors.ask),
        ),
      ),
    );
  }
}
