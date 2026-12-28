import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/core/components/code/code_view.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/diff_widgets.dart';

/// One changed part of a file, as code: coloured by its language, the line
/// numbers staying put while the lines scroll sideways together.
class DiffPart extends StatefulWidget {
  const DiffPart({
    super.key,
    required this.hunk,
    required this.path,
    this.header = true,
    this.onUndo,
  });
  final DiffHunk hunk;
  final String path;

  /// "Line 12 · class CartTotal" over it.
  final bool header;

  /// Puts this part back.
  final VoidCallback? onUndo;

  @override
  State<DiffPart> createState() => _DiffPartState();
}

class _DiffPartState extends State<DiffPart> {
  /// Lines drawn at once; the rest behind a button.
  static const _atOnce = 300;
  static const _mono = TextStyle(
    fontFamily: 'monospace',
    fontSize: 13,
    height: 1.55,
  );
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = CodeColors.of(context);
    final language = languageOf(widget.path);
    final green = DiffInk.added(context), red = DiffInk.removed(context);
    final scale = MediaQuery.textScalerOf(context);
    final height = scale.scale(13) * 1.55 + .85;
    final every = [
      for (final line in widget.hunk.lines)
        if (line.mark != r'\') line,
    ];
    final lines = _all || every.length <= _atOnce
        ? every
        : every.sublist(0, _atOnce);
    final digits = lines.fold(1, (most, l) {
      final own = '${l.mark == '-' ? l.oldNo : l.newNo}'.length;
      return own > most ? own : most;
    });
    final gutter = 26 + scale.scale(7.2) * (digits < 3 ? 3 : digits);
    Color? tint(String mark) => switch (mark) {
      '+' => green.withValues(alpha: dark ? .15 : .12),
      '-' => red.withValues(alpha: dark ? .17 : .10),
      _ => null,
    };
    Widget number(HunkLine line) => Container(
      height: height,
      width: gutter,
      color: tint(line.mark),
      child: Row(
        children: [
          CustomPaint(
            size: Size(4, height),
            painter: _Edge(line.mark, line.mark == '+' ? green : red),
          ),
          Expanded(
            child: ExcludeSemantics(
              child: Text(
                '${line.mark == '-' ? line.oldNo : line.newNo}',
                textAlign: TextAlign.end,
                maxLines: 1,
                style: _mono.copyWith(
                  fontSize: 12,
                  color: switch (line.mark) {
                    '+' => green,
                    '-' => red,
                    _ => colors.gutter,
                  },
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
      ),
    );
    Widget code(HunkLine line) => Container(
      height: height,
      color: tint(line.mark),
      padding: const EdgeInsets.only(right: 20),
      child: Text.rich(
        TextSpan(
          children: highlightLines(
            line.text.replaceAll('\t', '    '),
            language,
            colors,
          ).first,
        ),
        softWrap: false,
        semanticsLabel:
            switch (line.mark) {
              '+' => context.uiText('Ditambah: ', 'Added: '),
              '-' => context.uiText('Dihapus: ', 'Removed: '),
              _ => '',
            } +
            line.text,
        style: _mono.copyWith(color: colors.plain),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.header || widget.onUndo != null)
          Padding(
            padding: EdgeInsets.only(left: gutter, right: 4),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _title(context),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (widget.onUndo != null)
                    IconButton(
                      tooltip: context.uiText(
                        'Kembalikan bagian ini',
                        'Revert this part',
                      ),
                      onPressed: widget.onUndo,
                      iconSize: 19,
                      color: scheme.onSurfaceVariant,
                      icon: const Icon(Icons.undo),
                    ),
                ],
              ),
            ),
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(children: [for (final line in lines) number(line)]),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: box.maxWidth),
                    child: IntrinsicWidth(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [for (final line in lines) code(line)],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (lines.length < every.length)
          TextButton(
            onPressed: () => setState(() => _all = true),
            child: Text(
              context.uiText(
                '${every.length - lines.length} baris lagi',
                '${every.length - lines.length} more '
                    '${every.length - lines.length == 1 ? 'line' : 'lines'}',
              ),
            ),
          ),
      ],
    );
  }

  String _title(BuildContext context) {
    final lines = widget.hunk.lines;
    final now = lines.where((l) => l.newNo > 0).firstOrNull?.newNo;
    final line = now ?? lines.firstOrNull?.oldNo ?? 1;
    final name = widget.hunk.header
        .split('@@')
        .last
        .replaceFirst(RegExp(r'\s*[{:(]\s*$'), '')
        .trim();
    return [
      context.uiText('Baris $line', 'Line $line'),
      if (name.isNotEmpty) name,
    ].join(' · ');
  }
}

/// Solid for added, broken for removed: told apart without colour too.
class _Edge extends CustomPainter {
  const _Edge(this.mark, this.color);
  final String mark;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..color = color;
    if (mark == '+') canvas.drawRect(Offset.zero & size, ink);
    if (mark != '-') return;
    for (var y = 0.0; y < size.height; y += 3.5) {
      canvas.drawRect(Rect.fromLTWH(0, y, size.width, 2), ink);
    }
  }

  @override
  bool shouldRepaint(_Edge old) => old.mark != mark || old.color != color;
}
