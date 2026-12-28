import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// The colours of what was added and removed, readable on both themes.
abstract final class DiffInk {
  static bool _dark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;
  static Color added(BuildContext context) =>
      _dark(context) ? const Color(0xff5fbf85) : const Color(0xff1a7f45);
  static Color removed(BuildContext context) =>
      _dark(context) ? const Color(0xffe5767c) : const Color(0xffc4323a);
  static Color warning(BuildContext context) =>
      AppColors.ink(context, AppColors.ask);
}

class DiffCounts extends StatelessWidget {
  const DiffCounts(this.added, this.removed, {super.key, this.muted = false});
  final int added, removed;

  /// Decided already: no longer asking for attention.
  final bool muted;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: '+$added',
          style: muted ? null : TextStyle(color: DiffInk.added(context)),
        ),
        if (removed > 0 || added == 0) ...[
          const TextSpan(text: '  '),
          TextSpan(
            text: '−$removed',
            style: muted ? null : TextStyle(color: DiffInk.removed(context)),
          ),
        ],
      ],
    ),
    maxLines: 1,
    style: TextStyle(
      fontSize: 13,
      fontWeight: muted ? null : FontWeight.w600,
      color: muted ? Theme.of(context).colorScheme.onSurfaceVariant : null,
      fontFeatures: const [FontFeature.tabularFigures()],
    ),
  );
}

class DiffLineRow extends StatelessWidget {
  const DiffLineRow(this.line, {super.key});
  final HunkLine line;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (background, foreground) = switch (line.mark) {
      '+' => (
        AppColors.done.withValues(alpha: dark ? .16 : .2),
        dark ? const Color(0xffa8d5b8) : const Color(0xff1f5c38),
      ),
      '-' => (
        scheme.error.withValues(alpha: dark ? .18 : .12),
        dark ? const Color(0xfff0a8a8) : const Color(0xff8c1d1d),
      ),
      _ => (Colors.transparent, scheme.onSurface),
    };
    final number = line.mark == '-' ? line.oldNo : line.newNo;
    const mono = TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.4);
    return Container(
      color: background,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 40,
            child: Text(
              number == 0 ? '' : '$number',
              textAlign: TextAlign.end,
              style: mono.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 12,
            child: Text(
              line.mark == ' ' || line.mark == r'\' ? '' : line.mark,
              style: mono.copyWith(color: foreground),
            ),
          ),
          Expanded(
            child: Text(
              line.text,
              semanticsLabel:
                  switch (line.mark) {
                    '+' => context.uiText('Ditambah: ', 'Added: '),
                    '-' => context.uiText('Dihapus: ', 'Removed: '),
                    _ => '',
                  } +
                  line.text,
              style: mono.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

class DiffNote extends StatelessWidget {
  const DiffNote(this.message, {super.key});
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
    child: Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );
}
