import 'package:flutter/material.dart';

/// A few views of one page, under its bar. The picked one is raised.
class ViewSwitch extends StatelessWidget implements PreferredSizeWidget {
  const ViewSwitch({
    super.key,
    required this.views,
    required this.at,
    required this.onPick,
    this.alert,
  });
  final List<(String name, int? count)> views;
  final int at;
  final ValueChanged<int> onPick;

  /// The view whose count asks for the owner, in this colour.
  final (int view, Color color)? alert;

  @override
  Size get preferredSize => const Size.fromHeight(60);

  @override
  Widget build(BuildContext context) => Container(
    height: 48,
    margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      children: [
        for (final (i, (name, count)) in views.indexed)
          Expanded(
            // A longer name takes more of the width.
            flex: name.length + (count == null ? 6 : 7 + '$count'.length),
            child: _view(context, i, name, count),
          ),
      ],
    ),
  );

  Widget _view(BuildContext context, int i, String name, int? count) {
    final scheme = Theme.of(context).colorScheme;
    final picked = i == at;
    return Semantics(
      button: true,
      selected: picked,
      child: Material(
        color: !picked
            ? Colors.transparent
            : scheme.brightness == Brightness.light
            ? Colors.white
            : scheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(
          side: picked
              ? BorderSide(color: scheme.outlineVariant)
              : BorderSide.none,
          borderRadius: BorderRadius.circular(11),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => onPick(i),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              // With large text the name shrinks rather than being cut.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: name),
                      if (count != null)
                        TextSpan(
                          text: '  $count',
                          style: TextStyle(
                            fontWeight: FontWeight.w500,
                            color: alert?.$1 == i
                                ? alert!.$2
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: picked ? FontWeight.w700 : FontWeight.w500,
                    color: picked ? scheme.onSurface : scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
