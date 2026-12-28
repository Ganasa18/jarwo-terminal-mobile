import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/design.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_images.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/design_parts.dart';

/// Keep one zoom and pan transform while flipping between the two PNGs.
/// The comparison has no decision controls. Back returns to the original
/// screen and any selection the reviewer made there.
@RoutePage()
class DesignCompareScreen extends StatefulWidget {
  const DesignCompareScreen({
    super.key,
    required this.screen,
    required this.images,
    required this.before,
    required this.after,
  });

  final String screen;
  final ChatImages images;
  final (DesignSet, DesignImage) before, after;

  @override
  State<DesignCompareScreen> createState() => _DesignCompareScreenState();
}

class _DesignCompareScreenState extends State<DesignCompareScreen> {
  bool _after = false;

  @override
  Widget build(BuildContext context) {
    final (set, image) = _after ? widget.after : widget.before;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.screen, style: const TextStyle(fontSize: 16)),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: InteractiveViewer(
                maxScale: 5,
                child: Center(
                  child: KeyedSubtree(
                    key: ValueKey(image.path),
                    child: DesignPng(widget.images, image.path),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  '${designKind(context, set)} v${set.version}',
                  style: const TextStyle(color: Colors.white70),
                ),
              ),
            ),
            Material(
              color: Theme.of(context).scaffoldBackgroundColor,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: SegmentedButton<bool>(
                  expandedInsets: EdgeInsets.zero,
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: false,
                      label: Text(context.uiText('Sebelum', 'Before')),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text(context.uiText('Sesudah', 'After')),
                    ),
                  ],
                  selected: {_after},
                  onSelectionChanged: (v) => setState(() => _after = v.single),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
