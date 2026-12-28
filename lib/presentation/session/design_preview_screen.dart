
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/design.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/design_compare_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_images.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/design_parts.dart';
import 'package:jarwo_terminal_mobile/routing/route.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

class DesignPreviewScreen extends StatefulWidget {
  const DesignPreviewScreen({
    required this.set,
    required this.images,
    required this.actions,
    required this.start,
    required this.theme,
    required this.history,
  });

  final DesignSet set;
  final ChatImages images;
  final DesignActions actions;
  final int start;
  final String theme;
  final Iterable<DesignSet> history;

  @override
  State<DesignPreviewScreen> createState() => _DesignPreviewScreenState();
}

class _DesignPreviewScreenState extends State<DesignPreviewScreen> {
  late final _pages = PageController(initialPage: widget.start);
  late int _page = widget.start;
  late String _theme = widget.theme;

  /// Marking an area: dragging draws it instead of panning or paging.
  bool _marking = false;
  Offset? _anchor;
  DesignRegion? _region;

  Offset _fraction(Offset local, Size size) => Offset(
    (local.dx / size.width).clamp(0.0, 1.0),
    (local.dy / size.height).clamp(0.0, 1.0),
  );

  void _drag(Offset to) {
    final r = Rect.fromPoints(_anchor!, to);
    setState(() => _region = DesignRegion(r.left, r.top, r.width, r.height));
  }

  Widget _markable(DesignImage image) {
    final ratio = image.width > 0 && image.height > 0
        ? image.width / image.height
        : 9 / 19.5;
    return Center(
      child: AspectRatio(
        aspectRatio: ratio,
        child: LayoutBuilder(
          builder: (context, box) {
            final size = box.biggest;
            final r = _region;
            return GestureDetector(
              onPanStart: (d) {
                _anchor = _fraction(d.localPosition, size);
                _drag(_anchor!);
              },
              onPanUpdate: (d) => _drag(_fraction(d.localPosition, size)),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DesignPng(widget.images, image.path),
                  if (r != null)
                    Positioned(
                      left: r.left * size.width,
                      top: r.top * size.height,
                      width: r.width * size.width,
                      height: r.height * size.height,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.ask.withValues(alpha: .18),
                          border: Border.all(color: AppColors.ask, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final set = widget.set;
    final screens = set.screens;
    final screen = screens[_page];
    final current = screen.image(_theme);
    final previous = set.comparison(widget.history, screen, current.theme);
    final themes = screen.images.map((image) => image.theme).toSet();
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              screen.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16),
            ),
            Text(
              '${designKind(context, set)} v${set.version} · '
              '${_page + 1} / ${screens.length}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Colors.white60),
            ),
          ],
        ),
        actions: [
          if (previous != null)
            IconButton(
              tooltip: context.uiText('Bandingkan', 'Compare'),
              icon: const Icon(Icons.vertical_split_outlined),
              onPressed: () => Navigator.of(context).push(
                AppRoutes.designPreview(
                  (_) => DesignCompareScreen(
                    screen: screen.name,
                    images: widget.images,
                    before: previous,
                    after: (set, current),
                  ),
                ),
              ),
            ),
          if (!set.isResult && screens.isNotEmpty)
            IconButton(
              tooltip: _marking
                  ? context.uiText('Selesai menandai', 'Stop marking')
                  : context.uiText('Tandai area', 'Mark an area'),
              isSelected: _marking,
              icon: const Icon(Icons.highlight_alt),
              onPressed: () => setState(() {
                _marking = !_marking;
                if (!_marking) _region = null;
              }),
            ),
          if (themes.contains('terang') && themes.contains('gelap'))
            IconButton(
              tooltip: _theme == 'gelap'
                  ? context.uiText('Lihat tema terang', 'Show light theme')
                  : context.uiText('Lihat tema gelap', 'Show dark theme'),
              icon: Icon(
                _theme == 'gelap'
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
              ),
              onPressed: () => setState(() {
                _theme = _theme == 'gelap' ? 'terang' : 'gelap';
                _region = null;
              }),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pages,
              itemCount: screens.length,
              physics: _marking ? const NeverScrollableScrollPhysics() : null,
              onPageChanged: (i) => setState(() {
                _page = i;
                _region = null;
              }),
              itemBuilder: (context, i) => _marking
                  ? _markable(screens[i].image(_theme))
                  : InteractiveViewer(
                      maxScale: 5,
                      child: Center(
                        child: DesignPng(
                          widget.images,
                          screens[i].image(_theme).path,
                        ),
                      ),
                    ),
            ),
          ),
          if (_marking)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _region == null
                    ? context.uiText(
                        'Seret di gambar untuk menandai area.',
                        'Drag on the picture to mark an area.',
                      )
                    : context.uiText(
                        'Area ditandai. Seret lagi untuk mengganti.',
                        'Area marked. Drag again to replace it.',
                      ),
                style: const TextStyle(color: Colors.white70),
              ),
            ),
          if (screens.length > 1)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < screens.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: i == _page ? 18 : 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: i == _page ? Colors.white : Colors.white30,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
            ),
          if (!set.isResult)
            SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: DesignDecision(
                set: set,
                screen: _page,
                actions: widget.actions,
                dark: true,
                region: _region,
                theme: _theme,
              ),
            ),
        ],
      ),
    );
  }
}
