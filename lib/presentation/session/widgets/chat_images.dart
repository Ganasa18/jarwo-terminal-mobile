import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';

/// Session cache of encoded originals. Evicted uploads can be read from PC.
class ChatImages {
  ChatImages(this._fetch, {this.maxBytes = 24 * 1024 * 1024});

  final int maxBytes;
  int _size = 0;
  final Future<Uint8List?> Function(String path) _fetch;
  final _bytes = <String, Uint8List>{};
  final _loads = <String, Future<Uint8List?>>{};

  void keep(String path, Uint8List bytes) {
    _picked.add(path);
    _store(path, bytes);
  }

  void _store(String path, Uint8List bytes) {
    _size -= _bytes.remove(path)?.lengthInBytes ?? 0;
    _size += bytes.lengthInBytes;
    _bytes[path] = bytes;
    while (_size > maxBytes || _bytes.length > 64) {
      final first = _bytes.keys.first;
      _size -= _bytes.remove(first)!.lengthInBytes;
      _picked.remove(first);
      _checked.remove(first);
    }
  }

  final _picked = <String>{};

  Uint8List? cached(String path) {
    final bytes = _bytes.remove(path);
    if (bytes != null) _bytes[path] = bytes;
    return bytes;
  }

  Future<Uint8List?> retry(String path) {
    _checked.remove(path);
    return load(path);
  }

  Future<Uint8List?> load(String path) {
    final bytes = cached(path);
    if (bytes != null) return Future.value(bytes);
    final loading = _loads[path];
    if (loading != null) return loading;
    final last = _checked[path];
    if (last != null && DateTime.now().difference(last).inSeconds < 15) {
      return Future.value(null);
    }
    if (_checked.length >= 128) _checked.remove(_checked.keys.first);
    _checked[path] = DateTime.now();
    return _loads[path] = _fetch(path)
        .then((bytes) {
          if (bytes != null) _store(path, bytes);
          return bytes;
        }, onError: (Object _) => null)
        .whenComplete(() {
          _loads.remove(path);
        });
  }

  final _checked = <String, DateTime>{};

  /// An agent may render a picture again under the same name. Asks the PC
  /// again, at most every [every] per path; true when the bytes changed.
  Future<bool> revalidate(
    String path, {
    Duration every = const Duration(seconds: 30),
  }) async {
    final old = _bytes[path];
    final last = _checked[path];
    if (old == null ||
        _picked.contains(path) ||
        last != null && DateTime.now().difference(last) < every) {
      return false;
    }
    _checked[path] = DateTime.now();
    final Uint8List? bytes;
    try {
      bytes = await _fetch(path);
    } on Object {
      return false;
    }
    if (bytes == null || listEquals(bytes, old)) return false;
    _store(path, bytes);
    return true;
  }
}

class ChatAttachment extends StatefulWidget {
  const ChatAttachment(
    this.path,
    this.images, {
    super.key,
    this.width = 150,
    this.whole = false,
  });

  final String path;
  final ChatImages images;
  final double width;

  /// The whole picture on a quiet ground, not cut to fill the box.
  final bool whole;

  @override
  State<ChatAttachment> createState() => _ChatAttachmentState();
}

class _ChatAttachmentState extends State<ChatAttachment> {
  late Future<Uint8List?> _future;
  String get path => widget.path;
  ChatImages get images => widget.images;
  double get width => widget.width;
  double get _height => widget.whole ? width * 9 / 16 : width * 2 / 3;

  @override
  void initState() {
    super.initState();
    _future = images.load(path);
    _revalidate();
  }

  void _revalidate() {
    unawaited(
      images.revalidate(path).then((changed) {
        if (changed && mounted) setState(() {});
      }),
    );
  }

  @override
  void didUpdateWidget(ChatAttachment old) {
    super.didUpdateWidget(old);
    if (old.path != path || old.images != images) _future = images.load(path);
  }

  @override
  Widget build(BuildContext context) {
    final cached = images.cached(path);
    if (cached != null) return _thumb(context, cached);
    return FutureBuilder<Uint8List?>(
      key: ValueKey(path),
      future: _future,
      builder: (context, snap) => snap.data != null
          ? _thumb(context, snap.data!)
          : InkWell(
              onTap: snap.connectionState == ConnectionState.done
                  ? () => setState(() => _future = images.retry(path))
                  : null,
              child: _placeholder(
                context,
                loading: snap.connectionState != ConnectionState.done,
              ),
            ),
    );
  }

  Widget _thumb(BuildContext context, Uint8List bytes) => GestureDetector(
    onTap: () {
      final gallery = ChatGallery.of(context);
      final paths = gallery.contains(path) ? gallery : [path];
      showImageGallery(context, images, paths, paths.indexOf(path));
    },
    child: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        child: Image.memory(
          bytes,
          cacheWidth: (width * MediaQuery.devicePixelRatioOf(context)).round(),
          width: width,
          height: _height,
          errorBuilder: (_, error, stack) =>
              _placeholder(context, loading: false),
          fit: widget.whole ? BoxFit.contain : BoxFit.cover,
          gaplessPlayback: true,
        ),
      ),
    ),
  );

  Widget _placeholder(BuildContext context, {required bool loading}) {
    final scheme = Theme.of(context).colorScheme;
    final name = path.split(RegExp(r'[\\/]')).last;
    return Container(
      width: loading ? width : null,
      height: loading ? _height : null,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: loading
          ? const Center(
              child: SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.image_outlined,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 180),
                  child: Text(
                    context.uiText('$name · Coba lagi', '$name · Try again'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
              ],
            ),
    );
  }
}

/// Every picture of the conversation in order, once each: the full-screen
/// viewer swipes through them.
List<String> chatPictures(List<ChatItem> items, String cwd) {
  final seen = <String>{};
  return [
    for (final item in items)
      for (final path in switch (item.kind) {
        ChatKind.user || ChatKind.agent => item.pictures(cwd),
        ChatKind.tool => toolImages(item),
      })
        if (seen.add(path)) path,
  ];
}

class ChatGallery extends InheritedWidget {
  const ChatGallery({super.key, required this.paths, required super.child});

  final List<String> Function() paths;

  static List<String> of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ChatGallery>()?.paths() ?? const [];

  @override
  bool updateShouldNotify(ChatGallery old) => false;
}

/// Full screen: swipe left or right for the other pictures; pinch or
/// double-tap to zoom, drag to pan.
void showImageGallery(
  BuildContext context,
  ChatImages images,
  List<String> paths,
  int initial,
) {
  showDialog<void>(
    context: context,
    useSafeArea: false,
    builder: (dialogContext) => Dialog.fullscreen(
      backgroundColor: Colors.black,
      child: _Gallery(images, paths, initial.clamp(0, paths.length - 1)),
    ),
  );
}

class _Gallery extends StatefulWidget {
  const _Gallery(this.images, this.paths, this.initial);

  final ChatImages images;
  final List<String> paths;
  final int initial;

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  late final _pages = PageController(initialPage: widget.initial);
  late int _index = widget.initial;

  /// A zoomed picture pans instead of turning the page.
  bool _zoomed = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final paths = widget.paths;
    final name = paths[_index].split(RegExp(r'[\\/]')).last;
    return Stack(
      children: [
        Positioned.fill(
          child: PageView.builder(
            controller: _pages,
            physics: _zoomed ? const NeverScrollableScrollPhysics() : null,
            itemCount: paths.length,
            onPageChanged: (i) => setState(() {
              _index = i;
              _zoomed = false;
            }),
            itemBuilder: (context, i) => _ZoomPage(
              widget.images,
              paths[i],
              onZoom: (zoomed) {
                if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
              },
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  if (paths.length > 1)
                    Text(
                      '${_index + 1} / ${paths.length}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ZoomPage extends StatefulWidget {
  const _ZoomPage(this.images, this.path, {required this.onZoom});

  final ChatImages images;
  final String path;
  final ValueChanged<bool> onZoom;

  @override
  State<_ZoomPage> createState() => _ZoomPageState();
}

class _ZoomPageState extends State<_ZoomPage> {
  final _transform = TransformationController();
  late Future<Uint8List?> _bytes = widget.images.load(widget.path);
  TapDownDetails? _tap;
  bool _zoomed = false;

  @override
  void initState() {
    super.initState();
    _transform.addListener(() {
      final zoomed = _transform.value.getMaxScaleOnAxis() > 1.01;
      if (zoomed == _zoomed) return;
      _zoomed = zoomed;
      widget.onZoom(zoomed);
    });
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  void _toggleZoom() {
    if (_zoomed) {
      _transform.value = Matrix4.identity();
      return;
    }
    final at = _tap?.localPosition ?? Offset.zero;
    const scale = 2.5;
    _transform.value = Matrix4.identity()
      ..translateByDouble(-at.dx * (scale - 1), -at.dy * (scale - 1), 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
  }

  @override
  Widget build(BuildContext context) {
    final cached = widget.images.cached(widget.path);
    return FutureBuilder<Uint8List?>(
      future: _bytes,
      initialData: cached,
      builder: (context, snap) {
        final bytes = snap.data;
        if (bytes == null) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.white70),
            );
          }
          return Center(
            child: TextButton.icon(
              onPressed: () =>
                  setState(() => _bytes = widget.images.retry(widget.path)),
              icon: const Icon(Icons.refresh, color: Colors.white70),
              label: Text(
                context.uiText('Muat ulang gambar', 'Reload image'),
                style: const TextStyle(color: Colors.white70),
              ),
            ),
          );
        }
        return GestureDetector(
          onDoubleTapDown: (details) => _tap = details,
          onDoubleTap: _toggleZoom,
          child: InteractiveViewer(
            transformationController: _transform,
            minScale: 1,
            maxScale: 8,
            child: Center(child: Image.memory(bytes, gaplessPlayback: true)),
          ),
        );
      },
    );
  }
}
