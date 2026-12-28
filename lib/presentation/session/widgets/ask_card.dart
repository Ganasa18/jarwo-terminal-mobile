import 'package:flutter/material.dart';

import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';

/// What the CLI asks or shows, in the top part of the message box: a title,
/// a body that scrolls when it is long, and buttons that stay in view.
class AskCard extends StatelessWidget {
  const AskCard({
    super.key,
    required this.title,
    required this.children,
    this.foot,
    this.onClose,
    this.maxHeight,
  });

  final String title;
  final List<Widget> children;
  final Widget? foot;
  final VoidCallback? onClose;
  final double? maxHeight;

  @override
  Widget build(BuildContext context) {
    final height = maxHeight ?? MediaQuery.sizeOf(context).height * .6;
    // With the keyboard open, or a question of many lines, all of it scrolls.
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final pinned = height >= 300 * scale && title.length <= 120;
    final head = Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 6, 0),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.35,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          if (onClose != null)
            IconButton(
              tooltip: context.uiText('Tutup (Esc)', 'Close (Esc)'),
              onPressed: onClose,
              icon: const Icon(Icons.close, size: 20),
            ),
        ],
      ),
    );
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: height),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (pinned) head,
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!pinned) head,
                  ...children,
                  if (!pinned && foot != null) foot!,
                ],
              ),
            ),
          ),
          if (pinned && foot != null)
            Padding(padding: const EdgeInsets.only(bottom: 10), child: foot),
        ],
      ),
    );
  }
}

/// Words of the CLI under the title.
class AskText extends StatelessWidget {
  const AskText(this.text, {super.key, this.mono = false});

  final String text;
  final bool mono;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
    child: Text(
      text,
      style: TextStyle(
        fontSize: mono ? 13 : 14,
        height: 1.4,
        fontFamily: mono ? 'monospace' : null,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    ),
  );
}

/// One option: its number or box, name, a quiet tag, and what it means.
class AskRow extends StatelessWidget {
  const AskRow({
    super.key,
    required this.name,
    this.about = '',
    this.tag = '',
    this.number,
    this.ticked,
    this.on = false,
    required this.onTap,
  });

  final String name, about, tag;
  final int? number;

  /// Null where only one option can be chosen.
  final bool? ticked;

  /// In use, or where the CLI's cursor is.
  final bool on;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final quiet = scheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      child: Semantics(
        button: ticked == null,
        checked: ticked,
        child: Material(
          color: on
              ? scheme.onSurface.withValues(alpha: .07)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
                child: Row(
                  crossAxisAlignment: about.isEmpty
                      ? CrossAxisAlignment.center
                      : CrossAxisAlignment.start,
                  children: [
                    if (ticked case final ticked?)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: Icon(
                          ticked
                              ? Icons.check_box_rounded
                              : Icons.check_box_outline_blank_rounded,
                          size: 22,
                          color: ticked ? scheme.onSurface : quiet,
                        ),
                      )
                    else if (number != null)
                      ConstrainedBox(
                        constraints: const BoxConstraints(minWidth: 24),
                        child: Text(
                          '$number',
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.45,
                            fontWeight: FontWeight.w500,
                            color: quiet,
                          ),
                        ),
                      ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 15,
                                  height: 1.35,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (tag.isNotEmpty)
                                Text(
                                  tag,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: quiet,
                                  ),
                                ),
                            ],
                          ),
                          if (about.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 1),
                              child: Text(
                                about,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.35,
                                  color: quiet,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The card's buttons: the quiet one left, the main one right; above each
/// other where they do not fit.
class AskButtons extends StatelessWidget {
  const AskButtons({super.key, this.no, this.yes});

  final (String, VoidCallback?)? no, yes;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final buttons = [
      if (no case (final label, final action))
        OutlinedButton(
          onPressed: action,
          child: Text(label, textAlign: TextAlign.center),
        ),
      if (yes case (final label, final action))
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: scheme.onSurface,
            foregroundColor: scheme.surface,
          ),
          onPressed: action,
          child: Text(label, textAlign: TextAlign.center),
        ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      child: LayoutBuilder(
        builder: (context, room) {
          final scale = MediaQuery.textScalerOf(context).scale(1);
          final beside = buttons.length == 2 && room.maxWidth >= 224 * scale;
          final width = beside ? (room.maxWidth - 10) / 2 : room.maxWidth;
          return Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              for (final button in buttons)
                SizedBox(width: width, child: button),
            ],
          );
        },
      ),
    );
  }
}
