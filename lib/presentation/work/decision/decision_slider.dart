import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:jarwo_terminal_mobile/presentation/work/decision/liquid.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// One knob in the middle: to the right says yes, to the left says no. The
/// ring around it fills with the swipe, and only a full ring decides; let go
/// earlier and it slides back.
class DecisionSlider extends StatefulWidget {
  const DecisionSlider({
    super.key,
    required this.no,
    required this.yes,
    required this.onNo,
    required this.onYes,
  });
  final String no, yes;
  final VoidCallback onNo, onYes;

  static const height = 64.0;

  @override
  State<DecisionSlider> createState() => DecisionSliderState();
}

class DecisionSliderState extends State<DecisionSlider>
    with SingleTickerProviderStateMixin {
  /// -1 is no, 1 is yes.
  late final _at = AnimationController(
    vsync: this,
    lowerBound: -1,
    upperBound: 1,
    value: 0,
  );
  bool _decided = false;

  /// The decision was taken back: the knob returns to the middle.
  void back() {
    _decided = false;
    unawaited(
      _at.animateTo(
        0,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      ),
    );
  }

  @override
  void dispose() {
    _at.dispose();
    super.dispose();
  }

  void _move(double by) {
    if (_decided) return;
    _at.value += by;
    if (_at.value.abs() >= .985) unawaited(_decide(_at.value > 0));
  }

  Future<void> _decide(bool yes) async {
    if (_decided) return;
    _decided = true;
    unawaited(HapticFeedback.mediumImpact());
    await _at.animateTo(
      yes ? 1 : -1,
      duration: const Duration(milliseconds: 60),
    );
    // The closed ring is seen for a moment before the page moves.
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (mounted) (yes ? widget.onYes : widget.onNo)();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    customSemanticsActions: {
      CustomSemanticsAction(label: widget.no): () => unawaited(_decide(false)),
      CustomSemanticsAction(label: widget.yes): () => unawaited(_decide(true)),
    },
    child: LayoutBuilder(
      builder: (context, room) => AnimatedBuilder(
        animation: _at,
        builder: (context, _) =>
            _pill(context, (room.maxWidth - DecisionSlider.height) / 2),
      ),
    ),
  );

  Widget _pill(BuildContext context, double way) {
    const high = DecisionSlider.height;
    final scheme = Theme.of(context).colorScheme;
    final rose = AppColors.ink(context, AppColors.qa);
    final leaf = AppColors.ink(context, AppColors.done);
    final v = _at.value, far = v.abs();
    final tone = v > 0 ? leaf : rose;
    final light = v > 0 ? AppColors.done : AppColors.qa;
    // The whole colour of the answer after the first bit of the swipe: mixed
    // on the way it would be neither.
    final own = (far / .08).clamp(0.0, 1.0);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final rest = dark ? const Color(0xffdcdce0) : const Color(0xff5c5c63);
    Widget label(String text, Color color, double strength) => Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            text,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: color.withValues(alpha: strength.clamp(0, 1)),
            ),
          ),
        ),
      ),
    );
    return Container(
      height: high,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(high / 2),
        color: Color.lerp(
          scheme.surfaceContainerHigh,
          Color.alphaBlend(
            light.withValues(alpha: .14 + far * .12),
            scheme.surfaceContainerLow,
          ),
          own,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Row(
            children: [
              Expanded(child: label(widget.no, rose, 1 - own * 2)),
              const SizedBox(width: high),
              Expanded(child: label(widget.yes, leaf, 1 - own * 2)),
            ],
          ),
          // Behind the knob: what letting go at the end will do.
          Positioned(
            left: v > 0 ? 0 : high,
            right: v > 0 ? high : 0,
            top: 0,
            bottom: 0,
            child: ExcludeSemantics(
              child: label(
                v > 0 ? widget.yes : widget.no,
                scheme.onSurface,
                own * 2 - 1,
              ),
            ),
          ),
          Transform.translate(
            offset: Offset(v * way, 0),
            child: GestureDetector(
              key: const Key('knob'),
              behavior: HitTestBehavior.opaque,
              onHorizontalDragUpdate: (d) => _move(d.primaryDelta! / way),
              onHorizontalDragEnd: (_) => _decided ? null : back(),
              onHorizontalDragCancel: () => _decided ? null : back(),
              child: SizedBox(
                width: high,
                height: high,
                child: CustomPaint(
                  foregroundPainter: RingPainter(
                    sweep: v,
                    color: tone,
                    track: far == 0 ? null : light.withValues(alpha: .28 * own),
                    mark: far == 0 ? 0 : 1,
                    cross: v < 0,
                    ink: markInk.withValues(alpha: own),
                  ),
                  child: Center(
                    child: Container(
                      width: knobRadius * 2,
                      height: knobRadius * 2,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color.lerp(rest, light, own),
                      ),
                      child: Opacity(
                        opacity: 1 - own,
                        child: Icon(
                          Icons.swap_horiz,
                          size: 24,
                          color: dark ? markInk : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
