import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../domain/design.dart';
import '../l10n/interface_language.dart';
import 'chat_view.dart';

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
    required this.images,
    required this.actions,
  });

  /// Null while Buddy's list is still on its way.
  final DesignSet? set;
  final bool answered;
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
              Icon(Icons.image_outlined, size: 18, color: scheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  set == null
                      ? context.uiText('Rancangan desain', 'Design proposal')
                      : '${_designKind(context, set)} · ${set.title} · v${set.version}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              if (set != null) _Status(set, answered),
            ],
          ),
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
            SizedBox(
              height: 196,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: set.screens.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, i) => _Thumb(
                  screen: set.screens[i],
                  theme: theme,
                  images: images,
                  onTap: () => openDesign(context, set, images, actions, i),
                ),
              ),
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

class _Thumb extends StatelessWidget {
  const _Thumb({
    required this.screen,
    required this.theme,
    required this.images,
    required this.onTap,
  });

  final DesignScreen screen;
  final String theme;
  final ChatImages images;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 98,
      child: Column(
        children: [
          Expanded(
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
  });

  final DesignSet set;
  final int screen;
  final DesignActions actions;
  final bool dark;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: OutlinedButton(
          onPressed: () => unawaited(_revise(context, set, screen, actions)),
          child: Text(context.uiText('Minta revisi', 'Request changes')),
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
  DesignActions actions,
) async {
  final name = set.screens.isEmpty ? '' : set.screens[screen].name;
  final text = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _ReviseSheet(set: set, screen: name),
  );
  if (text == null || text.trim().isEmpty) return;
  final where = name.isEmpty ? '' : ', layar "$name"';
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
  int start,
) {
  unawaited(
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _Viewer(
          set: set,
          images: images,
          actions: actions,
          start: start,
          theme: Theme.of(context).brightness == Brightness.dark
              ? 'gelap'
              : 'terang',
        ),
      ),
    ),
  );
}

class _Viewer extends StatefulWidget {
  const _Viewer({
    required this.set,
    required this.images,
    required this.actions,
    required this.start,
    required this.theme,
  });

  final DesignSet set;
  final ChatImages images;
  final DesignActions actions;
  final int start;
  final String theme;

  @override
  State<_Viewer> createState() => _ViewerState();
}

class _ViewerState extends State<_Viewer> {
  late final _pages = PageController(initialPage: widget.start);
  late int _page = widget.start;
  late String _theme = widget.theme;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final set = widget.set;
    final screens = set.screens;
    final themes = {
      for (final s in screens)
        for (final i in s.images) i.theme,
    };
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              screens.isEmpty ? set.title : screens[_page].name,
              style: const TextStyle(fontSize: 16),
            ),
            Text(
              '${_designKind(context, set)} v${set.version} · '
              '${_page + 1} / ${screens.length}',
              style: const TextStyle(fontSize: 12, color: Colors.white60),
            ),
          ],
        ),
        actions: [
          if (themes.length > 1)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                style: const ButtonStyle(visualDensity: VisualDensity.compact),
                segments: [
                  ButtonSegment(
                    value: 'gelap',
                    label: Text(context.uiText('Gelap', 'Dark')),
                  ),
                  ButtonSegment(
                    value: 'terang',
                    label: Text(context.uiText('Terang', 'Light')),
                  ),
                ],
                selected: {_theme},
                onSelectionChanged: (v) => setState(() => _theme = v.first),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pages,
              itemCount: screens.length,
              onPageChanged: (i) => setState(() => _page = i),
              itemBuilder: (context, i) => InteractiveViewer(
                maxScale: 5,
                child: Center(
                  child: _Png(widget.images, screens[i].image(_theme).path),
                ),
              ),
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
              ),
            ),
        ],
      ),
    );
  }
}
