import 'dart:math' as math;

import 'package:flutter/material.dart';

const knobRadius = 23.0, ringRadius = 28.0, _ringWidth = 3.5;

/// The dark mark on a light knob.
const markInk = Color(0xff10171c);

/// The colour that rises over the page: [level] of the height, with waves on
/// top that are gone at both ends, so it starts and ends as nothing but the
/// edge of the screen.
class RisePainter extends CustomPainter {
  const RisePainter({
    required this.level,
    required this.phase,
    required this.front,
    required this.back,
  });
  final double level, phase;
  final Color front, back;

  @override
  void paint(Canvas canvas, Size s) {
    if (level <= 0) return;
    if (level >= 1) {
      canvas.drawRect(Offset.zero & s, Paint()..color = front);
      return;
    }
    final high = 15 * math.sin(math.pi * level);
    Path wave(double lift, double length, double shift) {
      final top = s.height * (1 - level) - lift;
      final path = Path()..moveTo(0, s.height);
      for (var i = 0; i <= 80; i++) {
        final x = s.width * i / 80;
        final turn = i / 80 * 2 * math.pi * length + phase + shift;
        path.lineTo(x, top + math.sin(turn) * high);
      }
      return path
        ..lineTo(s.width, s.height)
        ..close();
    }

    canvas
      ..drawPath(wave(high * .7, 1.1, 1.7), Paint()..color = back)
      ..drawPath(wave(0, .9, 0), Paint()..color = front);
  }

  @override
  bool shouldRepaint(RisePainter old) =>
      old.level != level || old.phase != phase || old.front != front;
}

/// The ring in the middle of the page stands this far above its centre.
const markUp = 33.0;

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
