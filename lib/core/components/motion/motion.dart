import 'package:flutter/material.dart';

/// A light entrance: fades in and rises 8 px once, when first built. A
/// rebuild with new data does not play it again, and it is skipped when
/// the system asks for less motion. [order] staggers the first few items
/// of a list; later ones appear together.
class Appear extends StatelessWidget {
  const Appear({super.key, required this.child, this.order = 0});

  final Widget child;
  final int order;

  static const _duration = Duration(milliseconds: 220);
  static const _step = 40;
  static const _maxStagger = 5;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return child;
    final delay = order.clamp(0, _maxStagger) * _step;
    final total = _duration.inMilliseconds + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      curve: Interval(delay / total, 1, curve: Curves.easeOutCubic),
      // The subtree is built once; only the fade and offset change per frame.
      child: child,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 8),
          child: child,
        ),
      ),
    );
  }
}

/// Swaps loading, error and content with a short cross-fade.
class FadeSwitch extends StatelessWidget {
  const FadeSwitch({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: const Duration(milliseconds: 200),
    switchInCurve: Curves.easeOut,
    switchOutCurve: Curves.easeIn,
    child: child,
  );
}
