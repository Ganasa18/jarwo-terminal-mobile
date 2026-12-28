import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/design.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/design_preview_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_images.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/design_parts.dart';
import 'package:jarwo_terminal_mobile/routing/route.dart';

/// A `tampilkan_desain` call in the chat: the screens as thumbnails, opened
/// full screen, with Setujui / Minta revisi for a mockup.
class DesignCard extends StatelessWidget {
  const DesignCard({
    super.key,
    required this.set,
    required this.answered,
    this.history = const [],
    required this.images,
    required this.actions,
  });

  /// Null while Buddy's list is still on its way.
  final DesignSet? set;
  final bool answered;
  final Iterable<DesignSet> history;
  final ChatImages images;
  final DesignActions actions;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final set = this.set;
    final theme = Theme.of(context).brightness == Brightness.dark
        ? 'gelap'
        : 'terang';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  set == null
                      ? context.uiText('Rancangan desain', 'Design proposal')
                      : [
                          designKind(context, set),
                          if (set.version > 1) 'v${set.version}',
                        ].join(' · '),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (set != null) _Status(set, answered),
            ],
          ),
          if (set != null) ...[
            const SizedBox(height: 4),
            Text(
              set.title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ],
          if (set != null && set.note.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              set.note,
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
          ],
          const SizedBox(height: 10),
          if (set == null)
            const SizedBox(
              height: 60,
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else
            LayoutBuilder(
              builder: (context, room) {
                final sizes = [
                  for (final s in set.screens)
                    _thumbSize(
                      s.image(theme),
                      // The next one shows at the edge: there is more.
                      set.screens.length == 1
                          ? room.maxWidth
                          : room.maxWidth * .86,
                    ),
                ];
                return SizedBox(
                  height:
                      sizes.map((s) => s.height).reduce(max) +
                      5 +
                      MediaQuery.textScalerOf(context).scale(11) * 1.5,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: set.screens.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, i) => _Thumb(
                      size: sizes[i],
                      screen: set.screens[i],
                      theme: theme,
                      images: images,
                      onTap: () => openDesign(
                        context,
                        set,
                        images,
                        actions,
                        i,
                        history: history,
                      ),
                    ),
                  ),
                );
              },
            ),
          if (set != null && !set.isResult) ...[
            const SizedBox(height: 10),
            DesignDecision(set: set, screen: 0, actions: actions),
          ],
        ],
      ),
    );
  }
}

class _Status extends StatelessWidget {
  const _Status(this.set, this.answered);

  final DesignSet set;
  final bool answered;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final waiting = !set.isResult && !answered;
    final screenCount = set.screens.length;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: waiting ? scheme.primaryContainer : scheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        set.isResult
            ? context.uiText(
                '$screenCount layar',
                screenCount == 1 ? '1 screen' : '$screenCount screens',
              )
            : waiting
            ? context.uiText('menunggu review', 'awaiting review')
            : context.uiText('ditanggapi', 'responded'),
        style: TextStyle(
          fontSize: 11.5,
          color: waiting ? scheme.onPrimaryContainer : scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// A PC screen fills the width in its own shape, so nothing is cut off; a
/// phone screen stands, and a long page shows its top.
Size _thumbSize(DesignImage image, double width) =>
    image.height > 0 && image.width >= image.height
    ? Size(width, width * image.height / image.width)
    : const Size(98, 176);

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.size,
    required this.screen,
    required this.theme,
    required this.images,
    required this.onTap,
  });

  final Size size;
  final DesignScreen screen;
  final String theme;
  final ChatImages images;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: size.width,
      child: Column(
        children: [
          SizedBox.fromSize(
            size: size,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: scheme.outlineVariant),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: DesignPng(
                    images,
                    screen.image(theme).path,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            screen.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// The screens full size: swipe between them, pinch to zoom, and switch
/// gelap / terang when the agent rendered both.
void openDesign(
  BuildContext context,
  DesignSet set,
  ChatImages images,
  DesignActions actions,
  int start, {
  Iterable<DesignSet> history = const [],
}) {
  final theme = Theme.of(context).brightness == Brightness.dark
      ? 'gelap'
      : 'terang';
  unawaited(
    Navigator.of(context, rootNavigator: true).push(
      AppRoutes.designPreview(
        (_) => DesignPreviewScreen(
          set: set,
          images: images,
          actions: actions,
          start: start,
          theme: theme,
          history: history,
        ),
      ),
    ),
  );
}
