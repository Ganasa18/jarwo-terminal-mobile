import 'dart:ui';

import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_models.dart';

/// A shape of a diagram the owner drew on the PC (`.jarwo/diagrams/*.diag`,
/// ui/src/shared/api/types.ts `DiagNode`).
class DiagramNode {
  DiagramNode.fromJson(Json j)
    : id = text(j, 'id'),
      shape = text(j, 'shape', 'rect'),
      label = text(j, 'text'),
      rect = Rect.fromLTWH(
        _num(j['x']),
        _num(j['y']),
        _num(j['w'], 140),
        _num(j['h'], 56),
      ),
      fill = _color(j['fill']),
      stroke = _color(j['stroke']),
      rows = [
        for (final row in objects(j['rows']))
          [
            text(row, 'name'),
            text(row, 'type'),
          ].where((s) => s.isNotEmpty).join(' · '),
      ];

  final String id, shape, label;
  final Rect rect;
  final Color? fill, stroke;

  /// A table's columns, one line each.
  final List<String> rows;

  /// Old files called these `box` and `round` (diagram.ts `normalize`).
  String get kind => switch (shape) {
    'box' => 'rect',
    'round' => 'stadium',
    _ => shape,
  };

  /// A table grows with its columns (diagram.ts `tableHeight`).
  Rect get bounds => kind == 'table'
      ? Rect.fromLTWH(
          rect.left,
          rect.top,
          rect.width,
          tableHead + (rows.isEmpty ? 1 : rows.length) * tableRow,
        )
      : rect;

  static const tableHead = 32.0, tableRow = 24.0;
}

class DiagramEdge {
  DiagramEdge.fromJson(Json j)
    : from = text(j, 'from'),
      to = text(j, 'to'),
      label = text(j, 'label'),
      arrow = text(j, 'end', 'arrow') != 'none';

  final String from, to, label;
  final bool arrow;
}

/// A flow diagram of a blueprint, read from the PC to be drawn here.
class FlowDiagram {
  FlowDiagram.fromJson(Json j)
    : nodes = objects(j['nodes']).map(DiagramNode.fromJson).toList(),
      edges = objects(j['edges']).map(DiagramEdge.fromJson).toList(),
      sequence = text(j, 'sequence');

  final List<DiagramNode> nodes;
  final List<DiagramEdge> edges;

  /// An "Urutan" diagram is its text; it has no shapes to draw.
  final String sequence;

  bool get isEmpty => nodes.isEmpty;

  DiagramNode? node(String id) {
    for (final n in nodes) {
      if (n.id == id) return n;
    }
    return null;
  }

  /// Every shape, with room around it for edge labels.
  Rect get bounds {
    if (nodes.isEmpty) return Rect.zero;
    var r = nodes.first.bounds;
    for (final n in nodes.skip(1)) {
      r = r.expandToInclude(n.bounds);
    }
    return r.inflate(24);
  }
}

/// The blueprint's flow diagrams are named `spec <blueprint> - <flow>`
/// (domains/spec/model/flow.ts); the phone shows only the flow.
String flowDiagramLabel(String blueprint, String diagram) {
  final prefix = 'spec $blueprint - ';
  return diagram.toLowerCase().startsWith(prefix.toLowerCase())
      ? diagram.substring(prefix.length)
      : diagram;
}

double _num(Object? v, [double fallback = 0]) =>
    v is num ? v.toDouble() : fallback;

/// `#rrggbb` from the PC's palette; anything else uses the theme.
Color? _color(Object? v) {
  if (v is! String) return null;
  final hex = v.startsWith('#') ? v.substring(1) : v;
  if (hex.length != 6) return null;
  final value = int.tryParse(hex, radix: 16);
  return value == null ? null : Color(0xFF000000 | value);
}
