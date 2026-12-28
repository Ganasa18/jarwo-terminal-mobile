import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:markdown/markdown.dart' as md;

const _tag = 'data-table';

/// Tables for a [MarkdownBody]: give it [syntaxes] as `blockSyntaxes` and
/// [builder] among its builders. The package's own table makes all columns
/// equally wide, which breaks words in two on a phone.
abstract final class MarkdownTables {
  static const syntaxes = <md.BlockSyntax>[_TableSyntax()];

  /// [image] stands for a picture in a cell; without it, its description does.
  static Map<String, MarkdownElementBuilder> builder(
    MarkdownStyleSheet style, {
    MarkdownImageBuilder? image,
  }) => {_tag: _TableBuilder(style, image)};
}

/// A Markdown table, its cells kept as they were written.
class _TableSyntax extends md.TableSyntax {
  const _TableSyntax();

  /// Only what [parse] will take. The package's own table syntax comes after
  /// this one, and the parser throws when two refuse the same lines in turn
  /// (a head with more cells than the line below it).
  @override
  bool canParse(md.BlockParser parser) =>
      super.canParse(parser) &&
      super.parse(
            md.BlockParser([parser.current, parser.next!], parser.document),
          ) !=
          null;

  @override
  md.Node? parse(md.BlockParser parser) {
    final table = super.parse(parser);
    if (table is! md.Element) return table;
    final rows = [
      for (final part in table.children!.whereType<md.Element>())
        for (final row in part.children!.whereType<md.Element>())
          [for (final cell in row.children!) cell.textContent.trim()],
    ];
    return md.Element(_tag, [])..attributes['rows'] = jsonEncode(rows);
  }
}

class _TableBuilder extends MarkdownElementBuilder {
  _TableBuilder(this.style, this.image);
  final MarkdownStyleSheet style;
  final MarkdownImageBuilder? image;

  @override
  bool isBlockElement() => true;

  @override
  Widget? visitElementAfterWithContext(
    BuildContext context,
    md.Element element,
    TextStyle? preferredStyle,
    TextStyle? parentStyle,
  ) {
    final rows = [
      for (final row in jsonDecode(element.attributes['rows']!) as List)
        (row as List).cast<String>(),
    ];
    return MarkdownTable(
      rows.first,
      rows.skip(1).toList(),
      style: style,
      image: image,
    );
  }
}

/// A table that reads like the text around it: no box, hairlines between the
/// rows, the first column in front and the others quieter.
///
/// Its columns share the page as a browser shares it: none narrower than its
/// longest word, the rest by how much each has to say. When that leaves cells
/// too tall it scrolls sideways instead, its first column staying in place.
class MarkdownTable extends StatefulWidget {
  const MarkdownTable(
    this.head,
    this.rows, {
    super.key,
    required this.style,
    this.image,
  });

  final List<String> head;
  final List<List<String>> rows;
  final MarkdownStyleSheet style;
  final MarkdownImageBuilder? image;

  @override
  State<MarkdownTable> createState() => _MarkdownTableState();
}

class _MarkdownTableState extends State<MarkdownTable> {
  static const _gap = 16.0;

  /// A cell with more lines than this makes its row hard to follow.
  static const _tallest = 3;

  /// Of a column on a table that scrolls.
  static const _widest = 200.0;
  static const _widestPinned = 120.0;

  /// A longer word (an address, a key) may break anywhere.
  static const _longestWord = 150.0;

  static final _break = RegExp(r'\s*<br\s*/?>\s*', caseSensitive: false);
  static final _link = RegExp(r'\[([^\]]*)\]\([^)]*\)');
  static const _nothing = {'', '-', '–', '—'};
  static final _number = RegExp(r'^[-+]?(Rp|\$|€)?\s?\d[\d.,]*\s?%?$');

  bool _moved = false, _more = true;

  /// The column that names the row: the second one when the first only counts.
  late int _main;

  /// Its writer already made the words that matter bold.
  late bool _emphasised;
  late List<bool> _numbers;

  @override
  void initState() {
    super.initState();
    _read();
  }

  /// A reply still being written grows its table row by row.
  @override
  void didUpdateWidget(MarkdownTable old) {
    super.didUpdateWidget(old);
    _read();
  }

  void _read() {
    final rows = widget.rows;
    _main =
        widget.head.length > 2 &&
            rows.every((r) => _plain(_cell(r, 0)).length <= 3)
        ? 1
        : 0;
    _emphasised = rows.any((r) => _cell(r, _main).contains('**'));
    _numbers = [
      for (var i = 0; i < widget.head.length; i++)
        i > 0 &&
            rows.any((r) => _number.hasMatch(_plain(_cell(r, i)))) &&
            rows.every((r) {
              final cell = _plain(_cell(r, i));
              return _nothing.contains(cell) || _number.hasMatch(cell);
            }),
    ];
  }

  String _cell(List<String> row, int column) =>
      column < row.length ? row[column].replaceAll(_break, '\n') : '';

  static String _plain(String cell) => cell
      .replaceAllMapped(_link, (m) => m[1]!)
      .replaceAll(RegExp(r'\*\*|__|`|~~'), '');

  /// A cell is a line of text: what would start a list, a heading or a quote
  /// on a page of its own is only a character here.
  static String _inline(String cell) => cell
      .replaceAllMapped(
        RegExp(
          r'^([-+*](?=\s|$)|#{1,6}(?=\s|$)|>|-{2,}$|={2,}$)',
          multiLine: true,
        ),
        (m) => '\\${m[0]}',
      )
      .replaceAllMapped(
        RegExp(r'^(\d+)([.)])(?=\s|$)', multiLine: true),
        (m) => '${m[1]}\\${m[2]}',
      );

  TextStyle _headStyle(BuildContext context) =>
      widget.style.tableBody!.copyWith(
        fontSize: 12.5,
        fontWeight: FontWeight.w500,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      );

  TextStyle _cellStyle(BuildContext context, int column) {
    final body = widget.style.tableBody!;
    final quiet = Theme.of(context).colorScheme.onSurfaceVariant;
    return column == _main
        ? (_emphasised ? body : body.copyWith(fontWeight: FontWeight.w600))
        : column < _main || !_numbers[column]
        ? body.copyWith(color: quiet)
        : body;
  }

  double _after(int column) => column == widget.head.length - 1
      ? 0
      : column < _main
      ? 12
      : _gap;

  /// Its colour and letters say it is code; a box in a cell this narrow only
  /// adds edges.
  TextStyle get _code => widget.style.code!.copyWith(
    fontSize: 13,
    backgroundColor: Colors.transparent,
  );

  /// [cell] as it will be drawn, for measuring.
  TextSpan _span(String cell, TextStyle style) {
    final text = cell.replaceAllMapped(_link, (m) => m[1]!);
    final spans = <TextSpan>[];
    var at = 0;
    for (final m in RegExp(r'`([^`]+)`|\*\*(.+?)\*\*').allMatches(text)) {
      spans
        ..add(TextSpan(text: text.substring(at, m.start)))
        ..add(
          m[1] != null
              ? TextSpan(text: m[1], style: _code)
              : TextSpan(
                  text: m[2]!.replaceAll('`', ''),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
        );
      at = m.end;
    }
    spans.add(TextSpan(text: text.substring(at)));
    return TextSpan(style: style, children: spans);
  }

  T _measure<T>(
    BuildContext context,
    String cell,
    TextStyle style,
    T Function(TextPainter) read, {
    double width = double.infinity,
  }) {
    final painter = TextPainter(
      // With the page's font and letter spacing, as [Text] draws it.
      text: _span(cell, DefaultTextStyle.of(context).style.merge(style)),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout(maxWidth: width);
    final value = read(painter);
    painter.dispose();
    return value;
  }

  /// The widest of a column, its name included.
  double _widestOf(
    BuildContext context,
    int column,
    double Function(TextPainter) read,
  ) => [
    _measure(context, widget.head[column], _headStyle(context), read),
    for (final row in widget.rows)
      _measure(context, _cell(row, column), _cellStyle(context, column), read),
  ].map((w) => w.ceilToDouble() + 2).reduce(max);

  /// The widths that fill [room], or null when the texts need more.
  List<double>? _fitted(
    BuildContext context,
    double room,
    List<double> natural,
  ) {
    final columns = natural.length;
    final gaps = [
      for (var i = 0; i < columns; i++) _after(i),
    ].reduce((a, b) => a + b);
    final free = room - gaps;
    final all = natural.reduce((a, b) => a + b);
    if (all <= free) {
      // The counting column stays narrow; the others share what is left.
      final spare = (free - all) / (columns - _main);
      return [
        for (var i = 0; i < columns; i++) natural[i] + (i < _main ? 0 : spare),
      ];
    }
    final least = [
      for (var i = 0; i < columns; i++)
        min(
          natural[i],
          min(_longestWord, _widestOf(context, i, (p) => p.minIntrinsicWidth)),
        ),
    ];
    final needed = least.reduce((a, b) => a + b);
    if (needed > free) return null;
    final want = [
      for (var i = 0; i < columns; i++) min(natural[i], 340) - least[i],
    ].map((w) => max(0.0, w)).toList();
    final wanted = want.reduce((a, b) => a + b);
    final widths = [
      for (var i = 0; i < columns; i++)
        least[i] +
            (free - needed) * (wanted == 0 ? 1 / columns : want[i] / wanted),
    ];
    for (final row in widget.rows) {
      for (var i = 0; i < columns; i++) {
        final lines = _measure(
          context,
          _cell(row, i),
          _cellStyle(context, i),
          (p) => p.computeLineMetrics().length,
          width: widths[i],
        );
        if (lines > _tallest) return null;
      }
    }
    return widths;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, room) {
      final natural = [
        for (var i = 0; i < widget.head.length; i++)
          _widestOf(context, i, (p) => p.width),
      ];
      final fitted = _fitted(context, room.maxWidth, natural);
      if (fitted != null) return _table(context, fitted);

      final scale = max(1, MediaQuery.textScalerOf(context).scale(10) / 10);
      final widths = [for (final w in natural) min(w, _widest * scale)];
      final table = _table(context, widths);
      final pinned = _moved && widths.first <= _widestPinned * scale
          ? widths.first + _after(0) / 2
          : 0.0;
      return Stack(
        children: [
          ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: (box) => _fade(box, pinned),
            child: NotificationListener<ScrollNotification>(
              onNotification: (n) {
                final moved = n.metrics.pixels > 0;
                final more = n.metrics.extentAfter > 1;
                if (moved != _moved || more != _more) {
                  setState(() {
                    _moved = moved;
                    _more = more;
                  });
                }
                // The page around it is not what scrolls.
                return true;
              },
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: table,
              ),
            ),
          ),
          if (pinned > 0) _pinned(table, pinned),
        ],
      );
    },
  );

  /// Clear of the column that stays, and fading out where more is to come.
  /// It takes away from the table instead of painting over it, so it fits any
  /// background.
  Shader _fade(Rect box, double pinned) {
    const solid = Colors.black, clear = Colors.transparent;
    final left = pinned / box.width;
    return LinearGradient(
      colors: [
        pinned > 0 ? clear : solid,
        pinned > 0 ? clear : solid,
        solid,
        solid,
        _more ? clear : solid,
      ],
      stops: [0, left, left + 14 / box.width, 1 - 28 / box.width, 1],
    ).createShader(box);
  }

  /// The same table once more, only its first column showing: its rows are as
  /// high as the others whatever the texts.
  Widget _pinned(Widget table, double width) => Positioned(
    top: 0,
    bottom: 0,
    left: 0,
    width: width,
    child: IgnorePointer(
      child: ExcludeSemantics(
        child: SelectionContainer.disabled(
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.topLeft,
              maxWidth: double.infinity,
              child: table,
            ),
          ),
        ),
      ),
    ),
  );

  Widget _text(String cell, TextStyle style) => MarkdownBody(
    data: _inline(cell),
    softLineBreak: true,
    styleSheet: widget.style.copyWith(p: style, code: _code),
    imageBuilder:
        widget.image ?? (uri, title, alt) => Text(alt ?? '', style: style),
  );

  Widget _table(BuildContext context, List<double> widths) {
    final line = Theme.of(context).colorScheme.outlineVariant;
    Widget cell(int i, EdgeInsets high, Widget child) => Padding(
      padding: high.copyWith(right: _after(i)),
      child: _numbers[i]
          ? Align(alignment: Alignment.topRight, child: child)
          : child,
    );
    return Table(
      columnWidths: {
        for (final (i, w) in widths.indexed) i: FixedColumnWidth(w + _after(i)),
      },
      children: [
        TableRow(
          children: [
            for (var i = 0; i < widths.length; i++)
              cell(
                i,
                const EdgeInsets.only(top: 4, bottom: 8),
                _text(widget.head[i], _headStyle(context)),
              ),
          ],
        ),
        for (final row in widget.rows)
          TableRow(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: line)),
            ),
            children: [
              for (var i = 0; i < widths.length; i++)
                cell(
                  i,
                  const EdgeInsets.symmetric(vertical: 12),
                  _text(_cell(row, i), _cellStyle(context, i)),
                ),
            ],
          ),
      ],
    );
  }
}
