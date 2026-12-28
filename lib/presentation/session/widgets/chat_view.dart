import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_models.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';
import 'package:jarwo_terminal_mobile/core/components/code/code_view.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/shared_file.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/file_card.dart';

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

/// The session as a conversation, laid out like Claude Code's remote view:
/// the owner's messages in bubbles, the agent's replies as text, and runs of
/// tool steps folded into one line that opens to show each step.
class ChatView extends StatefulWidget {
  const ChatView({
    super.key,
    required this.items,
    required this.images,
    required this.busy,
    required this.status,
    required this.elapsed,
    required this.empty,
    this.sent = 0,
    this.cwd = '',
    this.agentName = '',
    this.special,
    this.files,
  });

  final List<ChatItem> items;

  /// For the documents under messages; null shows them without actions.
  final FileActions? files;

  /// A widget of its own for some items (a design card), standing apart
  /// from the folded tool steps; null for the rest.
  final Widget? Function(ChatItem item)? special;

  /// The session folder, to find images a reply names by relative path.
  final String cwd;
  final String agentName;

  final ChatImages images;
  final bool busy;
  final String status, elapsed, empty;

  /// Bumped by the page on every send: the view jumps back to the bottom.
  final int sent;

  @override
  State<ChatView> createState() => _ChatViewState();

  /// Consecutive tool steps become one block; everything else stands alone.
  static List<List<ChatItem>> _blocks(
    List<ChatItem> items,
    bool Function(ChatItem item) alone,
  ) {
    final blocks = <List<ChatItem>>[];
    for (final item in items) {
      if (item.kind == ChatKind.user &&
          item.words.isEmpty &&
          item.images.isEmpty &&
          item.files.isEmpty) {
        continue;
      }
      if (item.kind == ChatKind.agent &&
          item.text.trim().isEmpty &&
          item.images.isEmpty) {
        continue;
      }
      if (item.kind == ChatKind.tool &&
          !alone(item) &&
          blocks.isNotEmpty &&
          blocks.last.first.kind == ChatKind.tool &&
          !alone(blocks.last.first)) {
        blocks.last.add(item);
      } else {
        blocks.add([item]);
      }
    }
    return blocks;
  }
}

class _ChatViewState extends State<ChatView> {
  final _scroll = ScrollController();
  bool _away = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final away = _scroll.hasClients && _scroll.offset > 400;
      if (away != _away) setState(() => _away = away);
    });
  }

  @override
  void didUpdateWidget(ChatView old) {
    super.didUpdateWidget(old);
    final next = widget.items.lastOrNull, previous = old.items.lastOrNull;
    final changed =
        next?.kind != previous?.kind ||
        next?.text != previous?.text ||
        next?.result != previous?.result;
    if (widget.sent != old.sent ||
        (changed &&
            !_away &&
            _scroll.hasClients &&
            !_scroll.position.isScrollingNotifier.value)) {
      _toBottom();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!_scroll.hasClients || _scroll.offset == 0) return;
    unawaited(
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      ),
    );
  });

  @override
  Widget build(BuildContext context) {
    final ChatView(:items, :images, :busy, :status, :elapsed, :empty) = widget;
    final special = widget.special;
    final blocks = ChatView._blocks(
      items,
      (item) => special?.call(item) != null,
    );
    if (blocks.isEmpty && !busy) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Text(
            empty,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
    final count = blocks.length + (busy ? 1 : 0);
    final list = _ChatGallery(
      paths: () => chatPictures(items, widget.cwd),
      child: SelectionArea(
        child: ListView.builder(
          controller: _scroll,
          reverse: true,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          itemCount: count,
          itemBuilder: (context, index) {
            if (busy && index == 0) return _Working(status, elapsed);
            final position = blocks.length - 1 - (index - (busy ? 1 : 0));
            final block = blocks[position];
            final own = special?.call(block.first);
            final item = Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child:
                  own ??
                  switch (block.first.kind) {
                    ChatKind.user => _UserBubble(
                      block.first,
                      images,
                      widget.cwd,
                      widget.files,
                    ),
                    ChatKind.agent => _AgentText(
                      block.first,
                      images,
                      widget.cwd,
                      files: widget.files,
                      author:
                          position == 0 ||
                              blocks[position - 1].first.kind != ChatKind.agent
                          ? widget.agentName
                          : '',
                    ),
                    ChatKind.tool => _ToolGroup(block, images),
                  },
            );
            return item;
          },
        ),
      ),
    );
    return Stack(
      children: [
        list,
        if (_away)
          Positioned(
            right: 16,
            bottom: 12,
            child: IconButton.filledTonal(
              tooltip: context.uiText('Ke pesan terbaru', 'Jump to latest'),
              onPressed: _toBottom,
              icon: const Icon(Icons.arrow_downward),
            ),
          ),
      ],
    );
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble(this.item, this.images, this.cwd, this.actions);
  final String cwd;
  final FileActions? actions;

  final ChatItem item;
  final ChatImages images;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final paths = item.pictures(cwd);
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: min(340, MediaQuery.sizeOf(context).width * .82),
        ),
        margin: const EdgeInsets.only(left: 36),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(6),
            bottomLeft: Radius.circular(20),
            bottomRight: Radius.circular(20),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (paths.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(bottom: item.words.isEmpty ? 0 : 8),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final path in paths) _Attachment(path, images),
                  ],
                ),
              ),
            if (item.files.isNotEmpty)
              Padding(
                padding: EdgeInsets.only(bottom: item.words.isEmpty ? 0 : 6),
                child: SentFiles(item.files, actions),
              ),
            if (item.words.isNotEmpty)
              Text(
                item.words,
                style: TextStyle(
                  fontSize: 15.5,
                  height: 1.42,
                  color: scheme.onSurface,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Attachment extends StatefulWidget {
  const _Attachment(
    this.path,
    this.images, {
    this.width = 150,
    this.whole = false,
  });

  final String path;
  final ChatImages images;
  final double width;

  /// The whole picture on a quiet ground, not cut to fill the box.
  final bool whole;

  @override
  State<_Attachment> createState() => _AttachmentState();
}

class _AttachmentState extends State<_Attachment> {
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
  void didUpdateWidget(_Attachment old) {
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
      final gallery = _ChatGallery.of(context);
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

class _ChatGallery extends InheritedWidget {
  const _ChatGallery({required this.paths, required super.child});

  final List<String> Function() paths;

  static List<String> of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_ChatGallery>()?.paths() ??
      const [];

  @override
  bool updateShouldNotify(_ChatGallery old) => false;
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

/// The agent's reply as markdown; images it names (a preview it rendered,
/// `![](…)`) follow as thumbnails, like Claude Code shows a shared file.
class _AgentText extends StatelessWidget {
  const _AgentText(
    this.item,
    this.images,
    this.cwd, {
    required this.author,
    this.files,
  });

  final ChatItem item;
  final String cwd, author;
  final FileActions? files;
  String get text => item.words;
  final ChatImages images;

  @override
  Widget build(BuildContext context) {
    final pictures = item.pictures(cwd);
    final shared = files == null ? const <SharedFile>[] : item.files;
    if (pictures.isEmpty && shared.isEmpty && author.isEmpty) {
      return _markdown(context);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (author.isNotEmpty) ...[
          Text(
            author,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
        ],
        if (text.isNotEmpty) _markdown(context),
        for (final file in shared)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: FileCard(file, files!),
          ),
        if (pictures.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final path in pictures)
                _Attachment(path, images, width: 280, whole: true),
            ],
          ),
        ],
      ],
    );
  }

  Widget _markdown(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final body = TextStyle(
      fontSize: 15.5,
      height: 1.5,
      color: scheme.onSurface,
    );
    final code = TextStyle(
      fontFamily: 'monospace',
      fontSize: 13.5,
      color: scheme.brightness == Brightness.dark
          ? const Color(0xffa9bfd6)
          : const Color(0xff316d9d),
      backgroundColor: scheme.surfaceContainerHighest,
    );
    return MarkdownBody(
      data: text,
      softLineBreak: true,
      styleSheet: MarkdownStyleSheet.fromTheme(theme).copyWith(
        p: body,
        listBullet: body,
        a: body.copyWith(
          color: scheme.primary,
          decoration: TextDecoration.underline,
        ),
        h1: body.copyWith(fontSize: 20, fontWeight: FontWeight.w700),
        h2: body.copyWith(fontSize: 18, fontWeight: FontWeight.w700),
        h3: body.copyWith(fontSize: 16.5, fontWeight: FontWeight.w700),
        strong: const TextStyle(fontWeight: FontWeight.w700),
        code: code,
        blockquote: body.copyWith(color: scheme.onSurfaceVariant),
        blockquoteDecoration: quoteDecoration(scheme),
        blockquotePadding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        // [MarkdownCodeBuilder] draws the box itself.
        codeblockPadding: EdgeInsets.zero,
        codeblockDecoration: const BoxDecoration(),
        tableBody: body.copyWith(fontSize: 13.5),
        tableHead: body.copyWith(fontSize: 13.5, fontWeight: FontWeight.w700),
        blockSpacing: 10,
      ),
      // Shown once, below the reply, from [mentionedImages].
      imageBuilder: (uri, title, alt) => const SizedBox.shrink(),
      builders: {'pre': MarkdownCodeBuilder()},
    );
  }
}

IconData _toolIcon(String kind) => switch (kind) {
  'read' => Icons.description_outlined,
  'edit' => Icons.edit_outlined,
  'search' => Icons.search,
  'web' => Icons.public,
  'plan' => Icons.checklist,
  'wait' => Icons.hourglass_empty,
  _ => Icons.terminal_rounded,
};

/// Lines added and removed by edit steps, for the green/red badge.
(int, int) _diffStat(List<ChatItem> tools) {
  var added = 0, removed = 0;
  for (final tool in tools) {
    if (tool.name == 'file_change') {
      try {
        final data = jsonDecode(tool.text);
        if (data is Json) {
          if (data['add'] case final int n) added += n;
          if (data['del'] case final int n) removed += n;
        }
      } on FormatException {
        // A truncated tool input has no reliable counts.
      }
      continue;
    }
    if (summarizeTool(tool.name, tool.text).kind != 'edit') continue;
    for (final (mark, _) in _detail(tool)) {
      if (mark == '+') added++;
      if (mark == '-') removed++;
    }
  }
  return (added, removed);
}

/// A short activity list for a run of tool steps. The sheet has the full run.
class _ToolGroup extends StatelessWidget {
  const _ToolGroup(this.tools, this.images);

  final List<ChatItem> tools;
  final ChatImages images;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = scheme.onSurfaceVariant;
    final indonesian =
        context.interfaceLanguage == InterfaceLanguage.indonesian;
    final label = tools.length == 1 && tools.first.name == 'screen'
        ? tools.first.text
        : groupLabel(tools, indonesian: indonesian);
    final pictures = {for (final tool in tools) ...toolImages(tool)}.toList();
    void openSteps() => _showSteps(context, label, tools);
    final visible = tools.take(3).toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.uiText('Aktivitas', 'Activity'),
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: muted,
          ),
        ),
        const SizedBox(height: 4),
        for (var i = 0; i < visible.length; i++) ...[
          if (i != 0) const Divider(),
          _activityRow(context, visible[i], openSteps),
        ],
        if (visible.length < tools.length)
          TextButton(
            onPressed: openSteps,
            child: Text(
              context.uiText(
                'Lihat semua aktivitas (${tools.length})',
                'See all activity (${tools.length})',
              ),
            ),
          ),
        if (pictures.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final path in pictures.take(6))
                _Attachment(path, images, width: 280, whole: true),
            ],
          ),
        ],
      ],
    );
  }

  Widget _activityRow(BuildContext context, ChatItem tool, VoidCallback onTap) {
    final scheme = Theme.of(context).colorScheme;
    final summary = summarizeTool(tool.name, tool.text);
    final verb = context.uiText(summary.indonesianVerb, summary.verb);
    final title = tool.name == 'screen'
        ? tool.text
        : summary.target.isEmpty
        ? verb
        : '$verb ${summary.target}';
    final (added, removed) = _diffStat([tool]);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Row(
            children: [
              Icon(
                _toolIcon(summary.kind),
                size: 17,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              if (added + removed > 0) ...[
                const SizedBox(width: 8),
                _DiffBadge(added, removed),
              ],
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

void _showSteps(BuildContext context, String title, List<ChatItem> tools) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: tools.length > 4 ? .7 : .5,
      minChildSize: .3,
      maxChildSize: .95,
      builder: (context, controller) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 16, 8),
            child: Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  icon: const Icon(Icons.close),
                ),
                Expanded(
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: tools.length,
              itemBuilder: (context, i) =>
                  _ToolStep(tools[i], last: i == tools.length - 1),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ToolStep extends StatefulWidget {
  const _ToolStep(this.tool, {required this.last});

  final ChatItem tool;
  final bool last;

  @override
  State<_ToolStep> createState() => _ToolStepState();
}

class _ToolStepState extends State<_ToolStep> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tool = widget.tool;
    final summary = summarizeTool(tool.name, tool.text);
    final screen = tool.name == 'screen';
    final (added, removed) = _diffStat([tool]);
    final hasDetail = _detail(tool).isNotEmpty;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The timeline: icon, then a thin line down to the next step.
          SizedBox(
            width: 30,
            child: Column(
              children: [
                const SizedBox(height: 12),
                Icon(
                  _toolIcon(summary.kind),
                  size: 20,
                  color: scheme.onSurfaceVariant,
                ),
                if (!widget.last)
                  Expanded(
                    child: Container(
                      width: 1.2,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      color: scheme.outlineVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: hasDetail
                      ? () => setState(() => _open = !_open)
                      : null,
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      children: [
                        Flexible(
                          child: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(
                                  text: screen
                                      ? tool.text
                                      : context.uiText(
                                          summary.indonesianVerb,
                                          summary.verb,
                                        ),
                                  style: TextStyle(
                                    color: scheme.onSurface,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                if (!screen && summary.target.isNotEmpty)
                                  TextSpan(
                                    text: '  ${summary.target}',
                                    style: TextStyle(
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                            maxLines: _open ? 4 : 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 16),
                          ),
                        ),
                        if (added + removed > 0) ...[
                          const SizedBox(width: 8),
                          _DiffBadge(added, removed),
                        ],
                      ],
                    ),
                  ),
                ),
                if (_open)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _DetailBox(tool),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DiffBadge extends StatelessWidget {
  const _DiffBadge(this.added, this.removed);

  final int added, removed;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget half(String text, Color fg, Color bg, BorderRadius radius) =>
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(color: bg, borderRadius: radius),
          child: Text(
            text,
            style: TextStyle(
              color: fg,
              fontFamily: 'monospace',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        half(
          '+$added',
          dark ? const Color(0xff5fd47e) : const Color(0xff1f7a3e),
          dark ? const Color(0xff16351f) : const Color(0xffdcf3e2),
          const BorderRadius.horizontal(left: Radius.circular(6)),
        ),
        half(
          '-$removed',
          dark ? const Color(0xffef6b7b) : const Color(0xffb52b39),
          dark ? const Color(0xff3a1820) : const Color(0xfff8dfe2),
          const BorderRadius.horizontal(right: Radius.circular(6)),
        ),
      ],
    );
  }
}

/// A tool's input and output: a diff for edits, the command and its output
/// for shell steps, the result for anything else.
List<(String, String)> _detail(ChatItem tool, {bool indonesian = true}) {
  if (tool.name == 'screen') {
    return tool.result.isEmpty ? const [] : [(' ', tool.result)];
  }
  Json args = const {};
  try {
    final value = jsonDecode(tool.text);
    if (value is Json) args = value;
  } on FormatException {
    // Plain-text input (Codex patches, scripts).
  }
  final lines = <(String, String)>[];
  void diff(Object? oldText, Object? newText) {
    if (oldText is! String || newText is! String) return;
    for (final l in const LineSplitter().convert(oldText)) {
      lines.add(('-', l));
    }
    for (final l in const LineSplitter().convert(newText)) {
      lines.add(('+', l));
    }
  }

  diff(
    args['old_string'] ?? args['oldString'],
    args['new_string'] ?? args['newString'],
  );
  for (final edit in objects(args['edits'])) {
    diff(
      edit['old_string'] ?? edit['oldText'],
      edit['new_string'] ?? edit['newText'],
    );
  }
  if (lines.isEmpty && args['content'] is String && tool.result.isEmpty) {
    for (final l
        in const LineSplitter().convert(args['content'] as String).take(40)) {
      lines.add(('+', l));
    }
  }
  if (tool.text.contains('*** Begin Patch')) {
    for (final l in const LineSplitter().convert(tool.text)) {
      if (l.startsWith('+') || l.startsWith('-')) {
        lines.add((l[0], l.substring(1)));
      }
    }
  }
  final summary = summarizeTool(tool.name, tool.text);
  if (lines.isEmpty && summary.kind == 'run') {
    final command = args['command'] ?? args['cmd'];
    lines.add(('\$', command is String ? command : summary.target));
  }
  if (tool.result.trim().isNotEmpty &&
      (summary.kind != 'edit' || lines.isEmpty)) {
    final out = const LineSplitter().convert(tool.result.trim());
    for (final l in out.take(60)) {
      lines.add((' ', l));
    }
    if (out.length > 60) {
      final more = out.length - 60;
      lines.add((
        ' ',
        indonesian ? '… $more baris lagi' : '… $more more lines',
      ));
    }
  }
  return lines;
}

/// The file a tool step works on, as the CLI gave it.
String _toolPath(ChatItem tool) {
  try {
    final value = jsonDecode(tool.text);
    if (value is Json) {
      for (final key in const [
        'file_path',
        'filePath',
        'path',
        'notebook_path',
        'file',
      ]) {
        if (value[key] case final String path when path.isNotEmpty) {
          return path;
        }
      }
    }
  } on FormatException {
    // Codex patches name their file inside.
  }
  return RegExp(
        r'\*\*\* (?:Update|Add|Delete) File: (.+)',
      ).firstMatch(tool.text)?[1]?.trim() ??
      '';
}

class _DetailBox extends StatelessWidget {
  const _DetailBox(this.tool);

  final ChatItem tool;

  @override
  Widget build(BuildContext context) {
    final lines = _detail(
      tool,
      indonesian: context.interfaceLanguage == InterfaceLanguage.indonesian,
    );
    final code = lines.where((l) => l.$1 != ' ').toList();
    final output = lines.where((l) => l.$1 == ' ').toList();
    if (code.isEmpty) return _plain(context, output);
    final summary = summarizeTool(tool.name, tool.text);
    final path = _toolPath(tool);
    final source = code.map((l) => l.$2).join('\n');
    final block = switch (code.first.$1) {
      r'$' => CodeBlock(source, language: 'shell', numbers: false),
      // A new file: its lines, numbered like an editor.
      _ when code.every((l) => l.$1 == '+') && summary.verb == 'Wrote' =>
        CodeBlock(source, language: languageOf(path)),
      _ => CodeBlock(
        source,
        language: languageOf(path),
        numbers: false,
        marks: [for (final l in code) l.$1],
      ),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (path.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              path,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        block,
        if (output.isNotEmpty) ...[
          const SizedBox(height: 6),
          _plain(context, output),
        ],
      ],
    );
  }

  Widget _plain(BuildContext context, List<(String, String)> lines) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final add = dark ? const Color(0xff8fbf98) : const Color(0xff23754f);
    final del = dark ? const Color(0xffcf8a8a) : const Color(0xffb52b39);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 2, bottom: 4),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: .6),
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(12),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Text.rich(
          TextSpan(
            children: [
              for (final (mark, line) in lines)
                TextSpan(
                  text: '${mark == ' ' ? '' : '$mark '}$line\n',
                  style: TextStyle(
                    color: switch (mark) {
                      '+' => add,
                      '-' => del,
                      '\$' => scheme.onSurface,
                      _ => scheme.onSurfaceVariant,
                    },
                  ),
                ),
            ],
          ),
          style: const TextStyle(
            fontFamily: 'monospace',
            fontSize: 12,
            height: 1.5,
          ),
        ),
      ),
    );
  }
}

/// "Working… · 2m 12s" with three pulsing dots, while the agent is busy.
class _Working extends StatefulWidget {
  const _Working(this.status, this.elapsed);

  final String status, elapsed;

  @override
  State<_Working> createState() => _WorkingState();
}

class _WorkingState extends State<_Working>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 10),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _pulse,
            builder: (context, _) => Row(
              children: [
                for (var i = 0; i < 3; i++)
                  Container(
                    width: 5,
                    height: 5,
                    margin: const EdgeInsets.only(right: 3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: JarwoColors.working.withValues(
                        alpha:
                            .35 +
                            .65 *
                                (1 - ((_pulse.value * 3 - i) % 3).clamp(0, 1)),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              widget.status.isEmpty
                  ? context.uiText('Bekerja…', 'Working…')
                  : '${widget.status.replaceAll(RegExp(r'[.…]+$'), '')}…',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: JarwoColors.working,
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (widget.elapsed.isNotEmpty)
            Text(
              '  ·  ${widget.elapsed}',
              style: TextStyle(color: muted, fontSize: 13.5),
            ),
        ],
      ),
    );
  }
}
