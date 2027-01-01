import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/road.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';
import 'package:jarwo_terminal_mobile/theme/app_text.dart';

const _ink = Color(0xff10161a);

Color roadTone(BuildContext context, RoadState s) => switch (s) {
  RoadState.done => AppColors.done,
  RoadState.now => AppColors.busy,
  RoadState.stop => AppColors.ask,
  RoadState.later => Theme.of(context).colorScheme.onSurfaceVariant,
};

/// A station as it is drawn.
class RoadSign {
  const RoadSign(this.icon, this.name, this.under, this.state, {this.onTap});
  final IconData icon;
  final String name, under;
  final RoadState state;
  final VoidCallback? onTap;
}

/// A winding road of stations. When it opens, the colour runs from the first
/// one to [reach], where it is now; later it only moves on from there. It
/// stands still once it has arrived.
class RoadView extends StatefulWidget {
  const RoadView(this.signs, {super.key, required this.reach});
  final List<RoadSign> signs;
  final int reach;

  static const gap = 102.0, first = 44.0, side = 56.0;
  static const opens = Duration(milliseconds: 900);

  @override
  State<RoadView> createState() => _RoadViewState();
}

class _RoadViewState extends State<RoadView> with TickerProviderStateMixin {
  /// How many stations the colour has come, and the ring around the one now.
  late final _line = AnimationController(vsync: this, upperBound: 12, value: 0);
  late final _ring = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );
  bool _opened = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_opened) return;
    _opened = true;
    _go(RoadView.opens);
  }

  @override
  void didUpdateWidget(RoadView old) {
    super.didUpdateWidget(old);
    if (old.reach != widget.reach) _go(const Duration(milliseconds: 650));
  }

  void _go(Duration time) {
    final to = widget.reach.toDouble();
    if (MediaQuery.disableAnimationsOf(context)) {
      _line.value = to;
      _ring.value = 1;
      return;
    }
    _ring.value = 0;
    unawaited(
      _line
          .animateTo(
            to,
            duration: to == _line.value ? Duration.zero : time,
            curve: Curves.easeInOutCubic,
          )
          .then((_) {
            if (mounted) unawaited(_ring.forward());
          }),
    );
  }

  @override
  void dispose() {
    _line.dispose();
    _ring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final signs = widget.signs;
    final scheme = Theme.of(context).colorScheme;
    // Large text needs more road between two stations.
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final gap = RoadView.gap * (scale > 1 ? scale : 1);
    return LayoutBuilder(
      builder: (context, room) {
        final w = room.maxWidth;
        Offset at(int i) => Offset(
          i.isEven ? RoadView.side : w - RoadView.side,
          RoadView.first + i * gap,
        );
        return RepaintBoundary(
          child: SizedBox(
            height: RoadView.first + (signs.length - 1) * gap + 48,
            child: CustomPaint(
              painter: _RoadPainter(
                line: _line,
                at: [for (var i = 0; i < signs.length; i++) at(i)],
                tones: [
                  for (final s in signs)
                    roadTone(
                      context,
                      s.state == RoadState.later ? RoadState.done : s.state,
                    ),
                ],
                ahead: scheme.surfaceContainerHighest,
              ),
              child: Stack(
                children: [
                  for (final (i, s) in signs.indexed)
                    _station(context, i, s, at(i), gap, w),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _station(
    BuildContext context,
    int i,
    RoadSign s,
    Offset at,
    double gap,
    double w,
  ) {
    final left = i.isEven;
    final scheme = Theme.of(context).colorScheme;
    final later = s.state == RoadState.later;
    final words = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: left
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.end,
      children: [
        Text(
          s.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: AppText.name.fontSize,
            height: 1.35,
            fontWeight: later ? FontWeight.w500 : FontWeight.w700,
            color: later ? scheme.onSurfaceVariant : null,
          ),
        ),
        Text(
          s.under,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: left ? TextAlign.start : TextAlign.end,
          style: AppText.sub(context).copyWith(
            color: s.state.here
                ? AppColors.ink(context, roadTone(context, s.state))
                : null,
          ),
        ),
      ],
    );
    final row = [
      SizedBox.square(dimension: 76, child: Center(child: _node(i, s))),
      const SizedBox(width: 8),
      Expanded(child: words),
    ];
    return Positioned(
      left: 0,
      right: 0,
      top: at.dy - gap / 2 + 6,
      height: gap - 12,
      child: Semantics(
        button: s.onTap != null,
        child: InkWell(
          onTap: s.onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Row(children: left ? row : row.reversed.toList()),
          ),
        ),
      ),
    );
  }

  /// Dim until the colour reaches it.
  Widget _node(int i, RoadSign s) => AnimatedBuilder(
    animation: Listenable.merge([_line, _ring]),
    builder: (context, _) {
      final scheme = Theme.of(context).colorScheme;
      final tone = roadTone(context, s.state);
      final lit = s.state == RoadState.later
          ? 0.0
          : ((_line.value - i + .22) / .22).clamp(0.0, 1.0);
      final ring = s.state.here ? Curves.easeOutBack.transform(_ring.value) : 0;
      return Stack(
        alignment: Alignment.center,
        children: [
          if (ring > 0)
            Container(
              width: 52 + 24.0 * ring,
              height: 52 + 24.0 * ring,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Color.alphaBlend(
                  tone.withValues(alpha: .24),
                  Theme.of(context).scaffoldBackgroundColor,
                ),
              ),
            ),
          Container(
            width: 52 + 4.0 * ring,
            height: 52 + 4.0 * ring,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Color.lerp(scheme.surfaceContainerHighest, tone, lit),
            ),
            child: Icon(
              lit < .5
                  ? s.icon
                  : switch (s.state) {
                      RoadState.stop => Icons.priority_high_rounded,
                      RoadState.done when s.icon == Icons.flag_outlined =>
                        Icons.flag_rounded,
                      RoadState.done => Icons.check_rounded,
                      _ => s.icon,
                    },
              size: 25,
              color: Color.lerp(scheme.onSurfaceVariant, _ink, lit),
            ),
          ),
        ],
      );
    },
  );
}

class _RoadPainter extends CustomPainter {
  _RoadPainter({
    required this.line,
    required this.at,
    required this.tones,
    required this.ahead,
  }) : super(repaint: line);
  final Animation<double> line;
  final List<Offset> at;
  final List<Color> tones;
  final Color ahead;

  @override
  void paint(Canvas canvas, Size size) {
    Paint brush() => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    for (var i = at.length - 1; i > 0; i--) {
      final a = at[i - 1], b = at[i], h = (b.dy - a.dy) * .62;
      final path = Path()
        ..moveTo(a.dx, a.dy)
        ..cubicTo(a.dx, a.dy + h, b.dx, b.dy - h, b.dx, b.dy);
      canvas.drawPath(path, brush()..color = ahead);
      final part = (line.value - (i - 1)).clamp(0.0, 1.0);
      if (part == 0) continue;
      final whole = path.computeMetrics().first;
      canvas.drawPath(
        part == 1 ? path : whole.extractPath(0, whole.length * part),
        brush()
          ..shader = ui.Gradient.linear(
            a,
            b,
            [tones[i - 1], tones[i]],
            const [.25, .85],
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) =>
      old.ahead != ahead ||
      old.at.length != at.length ||
      old.at.last != at.last ||
      old.tones.indexed.any((t) => t.$2 != tones[t.$1]);
}
