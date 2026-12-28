import 'dart:async';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:jarwo_terminal_mobile/domain/models/session/design.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/routing/route.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_view.dart';

/// What the owner can do with a design: put words in the composer (they
/// still press send), or send a revision request typed in the sheet.
class DesignActions {
  const DesignActions({required this.fill, required this.send});

  final void Function(String text) fill;
  final Future<void> Function(String text) send;
}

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
                          _designKind(context, set),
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
            _Decide(set: set, screen: 0, actions: actions),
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

String _designKind(BuildContext context, DesignSet set) => set.isResult
    ? context.uiText('Hasil', 'Result')
    : context.uiText('Rancangan', 'Proposal');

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
                  child: _Png(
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

/// A PNG from the PC, with a retry when it did not come.
class _Png extends StatefulWidget {
  const _Png(this.images, this.path, {this.fit = BoxFit.contain});

  final ChatImages images;
  final String path;
  final BoxFit fit;

  @override
  State<_Png> createState() => _PngState();
}

class _PngState extends State<_Png> {
  late Future<Uint8List?> _bytes = widget.images.load(widget.path);

  @override
  void didUpdateWidget(_Png old) {
    super.didUpdateWidget(old);
    if (old.path != widget.path) _bytes = widget.images.load(widget.path);
  }

  @override
  Widget build(BuildContext context) {
    final cached = widget.images.cached(widget.path);
    if (cached != null) return _image(cached);
    return FutureBuilder<Uint8List?>(
      future: _bytes,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(
            child: SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }
        final bytes = snap.data;
        if (bytes != null) return _image(bytes);
        return Center(
          child: IconButton(
            tooltip: context.uiText('Muat ulang gambar', 'Reload image'),
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                setState(() => _bytes = widget.images.retry(widget.path)),
          ),
        );
      },
    );
  }

  Widget _image(Uint8List bytes) => Image.memory(
    bytes,
    fit: widget.fit,
    alignment: Alignment.topCenter,
    gaplessPlayback: true,
  );
}

/// Minta revisi / Setujui for a mockup.
class _Decide extends StatelessWidget {
  const _Decide({
    required this.set,
    required this.screen,
    required this.actions,
    this.dark = false,
    this.region,
    this.theme = '',
  });

  final DesignSet set;
  final int screen;
  final DesignActions actions;
  final bool dark;

  /// The area the owner marked on the screen, sent with a revision.
  final DesignRegion? region;
  final String theme;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: OutlinedButton(
          onPressed: () => unawaited(
            _revise(
              context,
              set,
              screen,
              actions,
              region: region,
              theme: theme,
            ),
          ),
          child: Text(
            region == null
                ? context.uiText('Minta revisi', 'Request changes')
                : context.uiText('Revisi area ini', 'Revise this area'),
          ),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: FilledButton(
          onPressed: () {
            // Into the composer: the owner still presses send.
            actions.fill('${set.label} disetujui, lanjut implementasi.');
            if (ModalRoute.of(context)?.isCurrent == true &&
                Navigator.of(context).canPop() &&
                dark) {
              Navigator.of(context).pop();
            }
          },
          child: Text(context.uiText('Setujui', 'Approve')),
        ),
      ),
    ],
  );
}

Future<void> _revise(
  BuildContext context,
  DesignSet set,
  int screen,
  DesignActions actions, {
  DesignRegion? region,
  String theme = '',
}) async {
  final name = set.screens.isEmpty ? '' : set.screens[screen].name;
  final text = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _ReviseSheet(set: set, screen: name),
  );
  if (text == null || text.trim().isEmpty) return;
  var where = name.isEmpty ? '' : ', layar "$name"';
  if (region != null && set.screens.isNotEmpty) {
    where += ', ${region.describe(set.screens[screen].image(theme))}';
  }
  await actions.send('Revisi untuk ${set.label}$where: ${text.trim()}');
}

class _ReviseSheet extends StatefulWidget {
  const _ReviseSheet({required this.set, required this.screen});

  final DesignSet set;
  final String screen;

  @override
  State<_ReviseSheet> createState() => _ReviseSheetState();
}

class _ReviseSheetState extends State<_ReviseSheet> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final set = widget.set;
    final target = widget.screen.isEmpty ? set.title : widget.screen;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        18,
        8,
        18,
        18 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${context.uiText('Revisi', 'Revision')} · $target',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          Text(
            '${_designKind(context, set)} "${set.title}" v${set.version}',
            style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _text,
            autofocus: true,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: context.uiText(
                'Apa yang perlu diubah?',
                'What should change?',
              ),
              border: const OutlineInputBorder(),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.uiText('Batal', 'Cancel')),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: _text.text.trim().isEmpty
                      ? null
                      : () => Navigator.pop(context, _text.text),
                  child: Text(context.uiText('Kirim ke agen', 'Send to agent')),
                ),
              ),
            ],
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
        (_) => _Viewer(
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

/// Keep one zoom and pan transform while flipping between the two PNGs.
/// The comparison has no decision controls. Back returns to the original
/// screen and any selection the reviewer made there.
class _Comparison extends StatefulWidget {
  const _Comparison({
    required this.screen,
    required this.images,
    required this.before,
    required this.after,
  });

  final String screen;
  final ChatImages images;
  final (DesignSet, DesignImage) before, after;

  @override
  State<_Comparison> createState() => _ComparisonState();
}

class _ComparisonState extends State<_Comparison> {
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
                    child: _Png(widget.images, image.path),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  '${_designKind(context, set)} v${set.version}',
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

class _Viewer extends StatefulWidget {
  const _Viewer({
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
  State<_Viewer> createState() => _ViewerState();
}

class _ViewerState extends State<_Viewer> {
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
                  _Png(widget.images, image.path),
                  if (r != null)
                    Positioned(
                      left: r.left * size.width,
                      top: r.top * size.height,
                      width: r.width * size.width,
                      height: r.height * size.height,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: JarwoColors.ask.withValues(alpha: .18),
                          border: Border.all(color: JarwoColors.ask, width: 2),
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
              '${_designKind(context, set)} v${set.version} · '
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
                  (_) => _Comparison(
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
                        child: _Png(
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
              child: _Decide(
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
