import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// What a decision looks like while it is carried out: the slider's pill
/// floods, melts into the page, and the ring in the middle closes to a tick.

const knobRadius = 23.0, ringRadius = 28.0, _ringWidth = 3.5;

/// The dark mark on a light knob.
const markInk = Color(0xff10171c);

/// The slider's pill that melts into a page of liquid. One shape all the way:
/// [spread] floods the pill from the knob, [melt] takes its ends and corners
/// to the edges of the page, [level] is the surface as a part of the height
/// (the pill's own top at first).
class LiquidPainter extends CustomPainter {
  LiquidPainter({
    required this.pill,
    required this.knob,
    required this.spread,
    required this.melt,
    required this.level,
    required this.phase,
    required this.start,
    required this.front,
    required this.back,
    this.swell = 1,
  });
  final Rect pill;
  final Offset knob;
  final double spread, melt, level, phase;
  final Color start, front, back;

  /// How high the waves are.
  final double swell;

  Path _shape(Size s, double lift, double length, double shift) {
    final left = ui.lerpDouble(pill.left, 0, melt)!;
    final right = ui.lerpDouble(pill.right, s.width, melt)!;
    final bottom = ui.lerpDouble(pill.bottom, s.height, melt)!;
    final top = s.height * (1 - level) - lift * melt;
    final round = pill.height / 2 * (1 - melt);
    // Waves come up with the melting, so the pill's straight top never snaps.
    final high =
        (14 * math.sin(math.pi * level.clamp(0.0, 1.0)) + 4) * melt * swell;
    double inset(double x) {
      final d = round - math.min(x - left, right - x);
      return d <= 0 ? 0 : round - math.sqrt(math.max(0, round * round - d * d));
    }

    const n = 160;
    final path = Path();
    for (var i = 0; i <= n; i++) {
      final x = ui.lerpDouble(left, right, i / n)!;
      final wave = math.sin(x / s.width * 2 * math.pi * length + phase + shift);
      final y = top + inset(x) + wave * high;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    for (var i = n; i >= 0; i--) {
      final x = ui.lerpDouble(left, right, i / n)!;
      path.lineTo(x, bottom - inset(x));
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size s) {
    if (spread < 1) {
      canvas
        ..save()
        ..clipRRect(
          RRect.fromRectAndRadius(pill, Radius.circular(pill.height / 2)),
        )
        ..drawCircle(
          knob,
          ui.lerpDouble(knobRadius, pill.width, spread)!,
          Paint()..color = Color.lerp(start, front, spread)!,
        )
        ..restore();
      return;
    }
    canvas
      ..drawPath(_shape(s, 12 * swell, 1.1, 1.7), Paint()..color = back)
      ..drawPath(_shape(s, 0, .9, 0), Paint()..color = front);
  }

  @override
  bool shouldRepaint(LiquidPainter old) => true;
}

/// The ring and the mark in it: how far the swipe is, then that it is being
/// carried out, then the finished tick. [sweep] below 0 runs the other way
/// round.
class RingPainter extends CustomPainter {
  RingPainter({
    this.at,
    required this.sweep,
    required this.color,
    this.radius = ringRadius,
    this.turn = 0,
    this.track,
    this.mark = 0,
    this.cross = false,
    this.ink,
  });

  /// Its middle; the middle of the canvas when null.
  final Offset? at;
  final double sweep, radius, turn;

  /// How much of the tick (or the [cross]) is drawn.
  final double mark;
  final Color color;
  final Color? track, ink;
  final bool cross;

  @override
  void paint(Canvas canvas, Size s) {
    final c = at ?? s.center(Offset.zero);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _ringWidth
      ..strokeCap = StrokeCap.round;
    if (track != null) canvas.drawCircle(c, radius, line..color = track!);
    if (sweep != 0) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: radius),
        -math.pi / 2 + turn,
        sweep.clamp(-1.0, 1.0) * 2 * math.pi,
        false,
        line..color = color,
      );
    }
    if (mark <= 0) return;
    const u = ringRadius * .4;
    final path = Path();
    if (cross) {
      path
        ..moveTo(c.dx - u * .8, c.dy - u * .8)
        ..lineTo(c.dx + u * .8, c.dy + u * .8)
        ..moveTo(c.dx + u * .8, c.dy - u * .8)
        ..lineTo(c.dx - u * .8, c.dy + u * .8);
    } else {
      path
        ..moveTo(c.dx - u, c.dy + u * .05)
        ..lineTo(c.dx - u * .25, c.dy + u * .8)
        ..lineTo(c.dx + u * 1.05, c.dy - u * .7);
    }
    for (final m in path.computeMetrics()) {
      canvas.drawPath(
        m.extractPath(0, m.length * mark.clamp(0, 1)),
        line..color = ink ?? color,
      );
    }
  }

  @override
  bool shouldRepaint(RingPainter old) => true;
}

/// The colours of an answer: the knob, the liquid and the wave behind it.
class Tone {
  const Tone(this.knob, this.front, this.back);
  final Color knob, front, back;
}

/// The ring in the middle of the page stands this far above its centre, in
/// the page and in the flight back to the list.
const markUp = 33.0;

/// Under the ring: what the PC is doing, then what came of it. The heights
/// are fixed, so nothing moves when one text takes the place of the other.
class Verdict extends StatelessWidget {
  const Verdict({
    super.key,
    required this.doing,
    required this.did,
    this.under = '',
    this.busy = 0,
    this.done = 1,
    this.ring = false,
    this.cross = false,
  });
  final String doing, did, under;

  /// How visible the first text is, and how far the second has come.
  final double busy, done;

  /// Draws the closed ring too, where no [RingPainter] lies on the page.
  final bool ring, cross;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context).textTheme.bodyMedium!;
    Widget line(
      String text,
      double high,
      double size,
      FontWeight weight,
      double show,
    ) => Opacity(
      opacity: show.clamp(0, 1),
      child: SizedBox(
        height: high,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              text,
              style: base.copyWith(
                fontSize: size,
                fontWeight: weight,
                color: Colors.white,
              ),
            ),
          ),
        ),
      ),
    );
    return OverflowBox(
      minHeight: 0,
      maxHeight: 130,
      child: Column(
        children: [
          SizedBox(
            height: 64,
            width: 64,
            child: ring
                ? CustomPaint(
                    painter: RingPainter(
                      sweep: 1,
                      color: Colors.white,
                      mark: 1,
                      cross: cross,
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 14),
          Stack(
            alignment: Alignment.center,
            children: [
              line(doing, 30, 21, FontWeight.w700, busy * (1 - done * 2)),
              line(did, 30, 21, FontWeight.w700, done * 2 - 1),
            ],
          ),
          line(under, 22, 15, FontWeight.w400, done * 2 - 1),
        ],
      ),
    );
  }
}
