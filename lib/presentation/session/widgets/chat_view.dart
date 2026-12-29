import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:jarwo_terminal_mobile/core/components/code/code_view.dart';
import 'package:jarwo_terminal_mobile/core/components/table/markdown_table.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/shared_file.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_images.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/turn_changes_line.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/chat_tools.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/file_card.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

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
    this.onChanges,
    this.files,
  });

  final List<ChatItem> items;
  final VoidCallback? onChanges;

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
    final changes = liveChanges(items);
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
    final list = ChatGallery(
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
                    ChatKind.tool => ToolGroup(block, images),
                  },
            );
            final paths = changes[block.last];
            if (paths == null) return item;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                item,
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: LiveChangesLine(
                    files: paths.length,
                    onOpen: widget.onChanges,
                  ),
                ),
              ],
            );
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
                    for (final path in paths) ChatAttachment(path, images),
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
                ChatAttachment(path, images, width: 280, whole: true),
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
    final style = MarkdownStyleSheet.fromTheme(theme).copyWith(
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
      tableBody: body.copyWith(fontSize: 14, height: 1.4),
      blockSpacing: 10,
    );
    return MarkdownBody(
      data: text,
      softLineBreak: true,
      styleSheet: style,
      // Shown once, below the reply, from [mentionedImages].
      imageBuilder: (uri, title, alt) => const SizedBox.shrink(),
      blockSyntaxes: MarkdownTables.syntaxes,
      builders: {
        'pre': MarkdownCodeBuilder(),
        ...MarkdownTables.builder(style),
      },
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
                      color: AppColors.working.withValues(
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
                color: AppColors.working,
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
