import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_card.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_log.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/log/log_words.dart';
import 'package:jarwo_terminal_mobile/presentation/work/widgets/work_scope.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// The log is a terminal: its own dark colours, in the light theme too.
abstract final class LogColors {
  static const back = Color(0xff0d1117);
  static const edge = Color(0xff242c34);
  static const chip = Color(0xff2a3947);
  static const chipEdge = Color(0xff39434d);
  static const text = Color(0xffd5dbe1);
  static const dim = Color(0xff8b98a5);
  static const id = AppColors.busy;
  static const good = Color(0xff8fc3a3);
  static const warn = AppColors.ask;
  static const bad = Color(0xffff9e94);

  static Color of(LogTone tone) => switch (tone) {
    LogTone.plain => text,
    LogTone.dim => dim,
    LogTone.good => good,
    LogTone.warn => warn,
    LogTone.bad => bad,
  };
}

TextStyle logStyle([Color color = LogColors.text]) => TextStyle(
  fontFamily: 'monospace',
  fontSize: 12.5,
  height: 1.5,
  color: color,
);

/// One line as it stands in the terminal.
class LogRow {
  const LogRow({
    required this.at,
    required this.dated,
    required this.root,
    required this.blueprint,
    required this.board,
    required this.id,
    required this.text,
    required this.tone,
  });
  final DateTime at;

  /// False for a line of which the PC kept only the time of day.
  final bool dated;
  final String root, blueprint;

  /// The short name of the blueprint; empty when only one is shown.
  final String board;
  final String id, text;
  final LogTone tone;

  String get time => [
    at.hour,
    at.minute,
    at.second,
  ].map((n) => '$n'.padLeft(2, '0')).join(':');

  String get plain =>
      [time, board, id, text].where((s) => s.isNotEmpty).join(' ');
}

/// The lines of [boards] in the order they happened. [names] gives each
/// blueprint its short name, when more than one is shown.
List<LogRow> logRows(
  InterfaceLanguage l,
  List<BoardLog> boards, {
  Map<(String, String), String> names = const {},
  bool withId = true,
}) {
  final now = DateTime.now().toUtc();
  final midnight = DateTime.utc(now.year, now.month, now.day);
  final rows = <(int, int, LogRow)>[];
  for (final b in boards) {
    for (final line in b.lines) {
      final (text, tone) = logWords(l, line);
      rows.add((
        line.at,
        rows.length,
        LogRow(
          at: line.at > 0
              ? DateTime.fromMillisecondsSinceEpoch(line.at)
              : midnight
                    .add(Duration(milliseconds: int.tryParse(line.arg(1)) ?? 0))
                    .toLocal(),
          dated: line.at > 0,
          root: b.root,
          blueprint: b.name,
          board: names[(b.root, b.name)] ?? '',
          id: withId ? line.id : '',
          text: text,
          tone: tone,
        ),
      ));
    }
  }
  // What happened at the same moment keeps its order.
  rows.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2 - b.$2);
  return [for (final r in rows) r.$3];
}

/// "Kasir Merchant" is `kasir`, unless another blueprint begins like it.
Map<(String, String), String> shortNames(Iterable<(String, String)> boards) {
  String first(String name) => name.trim().toLowerCase().split(' ').first;
  final all = boards.toList();
  return {
    for (final b in all)
      b: all.where((o) => first(o.$2) == first(b.$2)).length == 1
          ? first(b.$2)
          : b.$2.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '-'),
  };
}

/// "--- 29 Des ---"
String logDay(InterfaceLanguage l, LogRow row) {
  if (!row.dated) return l.text('--- tanpa tanggal ---', '--- no date ---');
  final month = l
      .text(
        'Jan Feb Mar Apr Mei Jun Jul Agu Sep Okt Nov Des',
        'Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec',
      )
      .split(' ')[row.at.month - 1];
  return '--- ${row.at.day} $month ---';
}

/// Whether a new day begins with [row].
bool startsDay(LogRow? before, LogRow row) =>
    before == null ||
    before.dated != row.dated ||
    (row.dated &&
        (before.at.day != row.at.day || before.at.month != row.at.month));

/// An agent at work: on what, what it does this moment, and since when.
class LiveAgent {
  const LiveAgent(this.root, this.blueprint, this.card, this.session);
  final String root, blueprint;
  final WorkCard card;
  final TerminalSession session;

  /// "12m", "1h20m"
  String get since {
    final m = session.minutes;
    if (m < 1) return '';
    return m < 60 ? '${m}m' : '${m ~/ 60}h${m % 60}m';
  }
}

List<LiveAgent> liveAgents(WorkScope scope) => [
  for (final (root, b) in blueprintsOf(scope.pipeline))
    if (scope.root.isEmpty || root == scope.root)
      for (final c in b.cards ?? const <WorkCard>[])
        if (scope.terminal.session(switch (c.status) {
              'dikerjakan' => c.session,
              'review' => c.reviewer,
              'qa' => c.tester,
              _ => '',
            })
            case final s? when s.alive && s.status != 'done')
          LiveAgent(root, b.name, c, s),
];

class LogRowView extends StatelessWidget {
  const LogRowView(this.row, {super.key, this.onTap});
  final LogRow row;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${row.time} ', style: logStyle(LogColors.dim)),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  if (row.board.isNotEmpty)
                    TextSpan(
                      text: '${row.board} ',
                      style: logStyle(LogColors.dim),
                    ),
                  if (row.id.isNotEmpty)
                    TextSpan(text: '${row.id} ', style: logStyle(LogColors.id)),
                  TextSpan(
                    text: row.text,
                    style: logStyle(LogColors.of(row.tone)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class LiveRow extends StatelessWidget {
  const LiveRow(this.live, {super.key, this.onTap});
  final LiveAgent live;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('● ', style: logStyle(LogColors.id)),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${live.card.id} ',
                    style: logStyle(LogColors.id),
                  ),
                  TextSpan(text: live.session.detail, style: logStyle()),
                ],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(' ${live.since}', style: logStyle(LogColors.dim)),
        ],
      ),
    ),
  );
}
