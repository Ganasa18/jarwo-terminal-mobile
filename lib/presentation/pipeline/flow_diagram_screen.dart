import 'dart:async';
import 'dart:math' as math;

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/flow_diagram_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/motion/motion.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/load_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/flow_diagram.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';

/// One flow diagram of a blueprint, drawn from the shapes the PC keeps.
/// Pinch to zoom, drag to pan; it opens fitted to the screen width.
@RoutePage()
class FlowDiagramScreen extends StatelessWidget {
  const FlowDiagramScreen({
    super.key,
    required this.blueprint,
    required this.diagram,
  });

  final String blueprint, diagram;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) {
      final pipeline = context.read<PipelineCubit>();
      return FlowDiagramCubit(
        pipeline.api,
        root: pipeline.state.root,
        blueprint: blueprint,
        diagram: diagram,
      )..load();
    },
    child: const _Diagram(),
  );
}

class _Diagram extends StatefulWidget {
  const _Diagram();

  @override
  State<_Diagram> createState() => _DiagramState();
}

class _DiagramState extends State<_Diagram> {
  late final _cubit = context.read<FlowDiagramCubit>();
  final _transform = TransformationController();
  Size? _fittedTo;

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _fit(Size view, Rect bounds) {
    if (_fittedTo == view || bounds.isEmpty) return;
    _fittedTo = view;
    final scale = math.min(1.5, (view.width - 24) / bounds.width);
    final dx = (view.width - bounds.width * scale) / 2;
    _transform.value = Matrix4.identity()
      ..translateByDouble(dx, 12, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(flowDiagramLabel(_cubit.blueprint, _cubit.diagram)),
    ),
    body: BlocBuilder<FlowDiagramCubit, LoadState<FlowDiagram>>(
      // The loading spinner cross-fades into the drawing.
      builder: (context, state) => FadeSwitch(
        child: Builder(
          key: ValueKey(state is Loading),
          builder: (context) => _body(context, state),
        ),
      ),
    ),
  );

  Widget _body(BuildContext context, LoadState<FlowDiagram> state) {
    if (state is Loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state is Failed<FlowDiagram>) {
      return _Message(
        context.uiText(
          'Diagram tidak bisa dimuat: ${state.error}',
          'The diagram could not be loaded: ${state.error}',
        ),
        onRetry: () {
          _fittedTo = null;
          unawaited(_cubit.load());
        },
      );
    }
    final diagram = (state as Ready<FlowDiagram>).data;
    if (diagram.isEmpty) {
      return _Message(
        diagram.sequence.isNotEmpty
            ? diagram.sequence
            : context.uiText(
                'Diagram ini belum berisi bentuk.',
                'This diagram has no shapes yet.',
              ),
      );
    }
    final bounds = diagram.bounds;
    return LayoutBuilder(
      builder: (context, box) {
        _fit(box.biggest, bounds);
        return InteractiveViewer(
          transformationController: _transform,
          constrained: false,
          minScale: 0.1,
          maxScale: 6,
          boundaryMargin: const EdgeInsets.all(400),
          child: CustomPaint(
            size: bounds.size,
            painter: FlowDiagramPainter(diagram, Theme.of(context).colorScheme),
          ),
        );
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.message, {this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null) ...[
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onRetry,
              child: Text(context.uiText('Coba lagi', 'Try again')),
            ),
          ],
        ],
      ),
    ),
  );
}

/// Shapes, then the lines between them with elbows like the PC's
/// orthogonal route: down to the next step, around the side when a line
/// goes back up.
class FlowDiagramPainter extends CustomPainter {
  FlowDiagramPainter(this.diagram, this.scheme);

  final FlowDiagram diagram;
  final ColorScheme scheme;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = diagram.bounds.topLeft;
    canvas.translate(-origin.dx, -origin.dy);
    final line = Paint()
      ..color = scheme.onSurfaceVariant
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (final edge in diagram.edges) {
      final a = diagram.node(edge.from), b = diagram.node(edge.to);
      if (a == null || b == null) continue;
      final points = route(a.bounds, b.bounds);
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final p in points.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, line);
      if (edge.arrow) _arrow(canvas, points[points.length - 2], points.last);
      if (edge.label.isNotEmpty) _edgeLabel(canvas, points, edge.label);
    }
    for (final node in diagram.nodes) {
      _node(canvas, node);
    }
  }

  /// The elbows of a line from [a] to [b].
  static List<Offset> route(Rect a, Rect b) {
    if (b.top >= a.bottom - 1) {
      final from = a.bottomCenter, to = b.topCenter;
      final midY = (from.dy + to.dy) / 2;
      return [from, Offset(from.dx, midY), Offset(to.dx, midY), to];
    }
    if (b.left >= a.right - 1 || b.right <= a.left + 1) {
      final right = b.left >= a.right - 1;
      final from = right ? a.centerRight : a.centerLeft;
      final to = right ? b.centerLeft : b.centerRight;
      final midX = (from.dx + to.dx) / 2;
      return [from, Offset(midX, from.dy), Offset(midX, to.dy), to];
    }
    // Back up to an earlier step: around the right side of both.
    final side = math.max(a.right, b.right) + 24;
    return [
      a.centerRight,
      Offset(side, a.center.dy),
      Offset(side, b.center.dy),
      b.centerRight,
    ];
  }

  void _arrow(Canvas canvas, Offset from, Offset to) {
    final angle = (to - from).direction;
    const size = 8.0;
    final path = Path()
      ..moveTo(to.dx, to.dy)
      ..lineTo(
        to.dx - size * math.cos(angle - 0.45),
        to.dy - size * math.sin(angle - 0.45),
      )
      ..lineTo(
        to.dx - size * math.cos(angle + 0.45),
        to.dy - size * math.sin(angle + 0.45),
      )
      ..close();
    canvas.drawPath(path, Paint()..color = scheme.onSurfaceVariant);
  }

  void _edgeLabel(Canvas canvas, List<Offset> points, String label) {
    final at = Offset.lerp(points[1], points[2], 0.5)!;
    final painter = _text(label, 11, scheme.onSurfaceVariant, 120);
    final box = Rect.fromCenter(
      center: at,
      width: painter.width + 8,
      height: painter.height + 4,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, const Radius.circular(4)),
      Paint()..color = scheme.surface,
    );
    painter.paint(canvas, box.topLeft + const Offset(4, 2));
  }

  void _node(Canvas canvas, DiagramNode node) {
    final r = node.bounds;
    final kind = node.kind;
    final fill = Paint()..color = node.fill ?? scheme.surfaceContainerHigh;
    final stroke = Paint()
      ..color = node.stroke ?? scheme.outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    if (kind == 'group') {
      _dashed(canvas, r, stroke);
    } else if (kind != 'text') {
      final path = shapePath(kind, r);
      canvas.drawPath(path, fill);
      canvas.drawPath(path, stroke);
    }
    final color = scheme.onSurface;
    if (kind == 'table') {
      final head = Rect.fromLTWH(r.left, r.top, r.width, DiagramNode.tableHead);
      canvas.drawLine(head.bottomLeft, head.bottomRight, stroke);
      final title = _text(node.label, 12, color, r.width - 12, bold: true);
      title.paint(
        canvas,
        Offset(r.left + 6, head.center.dy - title.height / 2),
      );
      for (final (i, row) in node.rows.indexed) {
        final p = _text(row, 11, scheme.onSurfaceVariant, r.width - 12);
        p.paint(
          canvas,
          Offset(
            r.left + 6,
            head.bottom +
                i * DiagramNode.tableRow +
                (DiagramNode.tableRow - p.height) / 2,
          ),
        );
      }
      return;
    }
    // Text stays inside the narrower middle of a diamond or hexagon.
    final inset = switch (kind) {
      'diamond' => r.width * 0.22,
      'hexagon' || 'parallelogram' || 'trapezoid' => r.width * 0.12,
      _ => 6.0,
    };
    final painter = _text(
      node.label,
      12,
      color,
      math.max(20, r.width - inset * 2),
      center: true,
      maxLines: math.max(1, (r.height / 15).floor()),
    );
    painter.paint(
      canvas,
      Offset(r.center.dx - painter.width / 2, r.center.dy - painter.height / 2),
    );
  }

  /// The outline of a shape (ui/src/domains/diagram/model/diagram.ts
  /// `shapePath`); shapes not drawn here are boxes.
  static Path shapePath(String kind, Rect r) {
    final w = r.width, h = r.height, x = r.left, y = r.top;
    final s = math.min(w * 0.2, h * 0.5);
    Path poly(List<Offset> points) =>
        Path()..addPolygon([for (final p in points) p.translate(x, y)], true);
    return switch (kind) {
      'rounded' =>
        Path()..addRRect(
          RRect.fromRectAndRadius(r, Radius.circular(math.min(12, h / 3))),
        ),
      'stadium' =>
        Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(h / 2))),
      'ellipse' || 'cloud' => Path()..addOval(r),
      'diamond' => poly([
        Offset(w / 2, 0),
        Offset(w, h / 2),
        Offset(w / 2, h),
        Offset(0, h / 2),
      ]),
      'triangle' => poly([Offset(w / 2, 0), Offset(w, h), Offset(0, h)]),
      'parallelogram' => poly([
        Offset(s, 0),
        Offset(w, 0),
        Offset(w - s, h),
        Offset(0, h),
      ]),
      'trapezoid' => poly([
        Offset.zero,
        Offset(w, 0),
        Offset(w - s, h),
        Offset(s, h),
      ]),
      'hexagon' => poly([
        Offset(s, 0),
        Offset(w - s, 0),
        Offset(w, h / 2),
        Offset(w - s, h),
        Offset(s, h),
        Offset(0, h / 2),
      ]),
      'cylinder' =>
        Path()..addRRect(
          RRect.fromRectAndRadius(
            r,
            Radius.elliptical(w / 2, math.min(h * 0.15, 14)),
          ),
        ),
      _ => Path()..addRect(r),
    };
  }

  void _dashed(Canvas canvas, Rect r, Paint paint) {
    const dash = 6.0, gap = 4.0;
    for (final (a, b) in [
      (r.topLeft, r.topRight),
      (r.topRight, r.bottomRight),
      (r.bottomRight, r.bottomLeft),
      (r.bottomLeft, r.topLeft),
    ]) {
      final length = (b - a).distance;
      final step = (b - a) / length;
      for (var d = 0.0; d < length; d += dash + gap) {
        canvas.drawLine(
          a + step * d,
          a + step * math.min(d + dash, length),
          paint,
        );
      }
    }
  }

  TextPainter _text(
    String text,
    double size,
    Color color,
    double width, {
    bool bold = false,
    bool center = false,
    int maxLines = 1,
  }) => TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
        fontSize: size,
        color: color,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
        height: 1.2,
      ),
    ),
    textAlign: center ? TextAlign.center : TextAlign.start,
    textDirection: TextDirection.ltr,
    maxLines: maxLines,
    ellipsis: '…',
  )..layout(maxWidth: width);

  @override
  bool shouldRepaint(FlowDiagramPainter old) =>
      old.diagram != diagram || old.scheme != scheme;
}
