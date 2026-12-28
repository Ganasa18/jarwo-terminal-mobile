import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/attachment.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/file_card.dart';

const terminalKeys = [
  ('Esc', '\x1b'),
  ('Tab', '\t'),
  ('↑', '\x1b[A'),
  ('↓', '\x1b[B'),
  ('Ctrl C', '\x03'),
  ('⇧Tab', '\x1b[Z'),
  ('Enter', '\r'),
];

/// The message box, part of the screen's bottom edge: one line while nothing
/// is written; with the keyboard or a message it also has the attachments,
/// the model picker, and one round button that sends, or interrupts the
/// agent while it works.
class Composer extends StatefulWidget {
  const Composer({
    super.key,
    required this.controller,
    required this.focus,
    required this.images,
    this.files = const [],
    required this.hint,
    required this.enabled,
    required this.sending,
    required this.busy,
    required this.usage,
    required this.model,
    required this.onModel,
    required this.canKeys,
    required this.onAdd,
    required this.onRemoveImage,
    this.onRemoveFile,
    required this.onSend,
    required this.onInterrupt,
    required this.onKey,
    required this.onChanged,
    this.top,
  });

  /// What the CLI asks or shows, as the upper part of the box.
  final Widget? top;
  final TextEditingController controller;
  final FocusNode focus;
  final List<PendingImage> images;
  final List<PendingFile> files;
  final String hint;

  /// How full the agent's context is, in the CLI's words.
  final String usage;
  final bool enabled, sending, busy;

  /// The terminal's keys may be opened: no card brings its own.
  final bool canKeys;
  final String model;
  final VoidCallback? onModel;
  final VoidCallback onAdd, onSend, onInterrupt, onChanged;
  final void Function(int index) onRemoveImage;
  final void Function(PendingFile file)? onRemoveFile;
  final void Function(String data) onKey;

  @override
  State<Composer> createState() => _ComposerState();
}

class _ComposerState extends State<Composer> {
  bool _keys = false;

  bool get _hasMessage =>
      widget.controller.text.trim().isNotEmpty ||
      widget.images.isNotEmpty ||
      widget.files.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final focused = widget.focus.hasFocus;
    final open = focused || _hasMessage;
    final keys = focused && widget.canKeys;
    return CustomPaint(
      foregroundPainter: _TopEdge(
        widget.top == null
            ? scheme.outlineVariant
            : scheme.outline.withValues(alpha: .55),
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: _TopEdge.corner),
        child: ColoredBox(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.top case final top?) ...[
                top,
                const Divider(height: 1),
              ] else if (focused)
                _Grip(onDown: widget.focus.unfocus),
              Padding(
                // Keeps the field, and with it the keyboard, when the parts
                // around it come and go.
                key: const ValueKey('field'),
                padding: open
                    ? const EdgeInsets.fromLTRB(18, 12, 18, 10)
                    : const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Row(
                  children: [
                    if (!open) ...[
                      _addButton(context),
                      const SizedBox(width: 14),
                    ],
                    Expanded(key: const ValueKey('text'), child: _field()),
                    if (!open && widget.busy) ...[
                      const SizedBox(width: 10),
                      _stopButton(context),
                    ],
                  ],
                ),
              ),
              if (open) ...[
                if (widget.images.isNotEmpty) _images(),
                if (widget.files.isNotEmpty) _files(),
                _tools(context, keys),
              ],
              if (keys && _keys)
                TerminalKeyBar(enabled: widget.enabled, onKey: widget.onKey),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field() => TextField(
    controller: widget.controller,
    focusNode: widget.focus,
    enabled: widget.enabled && !widget.sending,
    minLines: 1,
    maxLines: 6,
    textCapitalization: TextCapitalization.sentences,
    onChanged: (_) => widget.onChanged(),
    style: const TextStyle(fontSize: 16),
    // Theme sets filled + enabledBorder globally; strip them here.
    decoration: InputDecoration.collapsed(hintText: widget.hint, filled: false)
        .copyWith(
          hintMaxLines: 1,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          disabledBorder: InputBorder.none,
        ),
  );

  Widget _images() => SizedBox(
    height: 90,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 4, 10),
      children: [
        for (var i = 0; i < widget.images.length; i++)
          _Thumb(
            widget.images[i],
            onRemove: widget.sending ? null : () => widget.onRemoveImage(i),
          ),
      ],
    ),
  );

  Widget _files() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.fromLTRB(16, 4, 8, 6),
    child: Row(
      children: [
        for (final file in widget.files)
          FileChip(
            file,
            key: ObjectKey(file),
            onRemove: widget.sending
                ? null
                : () => widget.onRemoveFile?.call(file),
          ),
      ],
    ),
  );

  Widget _tools(BuildContext context, bool keys) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
      child: Row(
        children: [
          _addButton(context),
          const SizedBox(width: 6),
          // Takes all that is left: send stays at the right edge.
          Expanded(
            child: Row(
              children: [
                if (widget.model.isNotEmpty || widget.onModel != null)
                  Flexible(
                    child: _ModelButton(
                      widget.model.isEmpty ? 'Model' : widget.model,
                      onTap: widget.onModel,
                    ),
                  ),
                if (widget.usage.isNotEmpty)
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        widget.usage,
                        maxLines: 2,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.2,
                          color: muted,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (keys)
            IconButton(
              tooltip: _keys
                  ? context.uiText(
                      'Sembunyikan tombol terminal',
                      'Hide terminal keys',
                    )
                  : context.uiText(
                      'Tampilkan tombol terminal',
                      'Show terminal keys',
                    ),
              onPressed: () => setState(() => _keys = !_keys),
              icon: Icon(
                _keys ? Icons.keyboard_hide_outlined : Icons.keyboard_outlined,
                color: muted,
              ),
            ),
          const SizedBox(width: 4),
          if (_hasMessage || !widget.busy)
            IconButton.filled(
              tooltip: context.uiText('Kirim', 'Send'),
              onPressed: widget.enabled && _hasMessage && !widget.sending
                  ? widget.onSend
                  : null,
              icon: widget.sending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.arrow_upward),
            )
          else
            _stopButton(context),
        ],
      ),
    );
  }

  Widget _addButton(BuildContext context) => _RoundButton(
    Icons.add,
    tooltip: context.uiText('Tambahkan ke pesan', 'Add to message'),
    onPressed: widget.enabled && !widget.sending ? widget.onAdd : null,
  );

  Widget _stopButton(BuildContext context) => _RoundButton(
    Icons.stop_rounded,
    tooltip: context.uiText('Interupsi agen (Esc)', 'Interrupt agent (Esc)'),
    onPressed: widget.enabled ? widget.onInterrupt : null,
  );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton(
    this.icon, {
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton.filledTonal(
      tooltip: tooltip,
      style: IconButton.styleFrom(
        backgroundColor: scheme.surfaceContainerHighest,
        foregroundColor: scheme.onSurface,
      ),
      onPressed: onPressed,
      icon: Icon(icon),
    );
  }
}

/// Pulled down, it puts the keyboard away.
class _Grip extends StatelessWidget {
  const _Grip({required this.onDown});

  final VoidCallback onDown;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onVerticalDragEnd: (drag) {
      if ((drag.primaryVelocity ?? 0) > 0) onDown();
    },
    child: Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.outlineVariant,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    ),
  );
}

/// A hairline along the top and its two corners, so the box reads as the
/// screen's edge and not as a card on it.
class _TopEdge extends CustomPainter {
  const _TopEdge(this.color);

  static const corner = Radius.circular(24);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..moveTo(0, corner.y)
      ..arcToPoint(Offset(corner.x, 0), radius: corner)
      ..lineTo(size.width - corner.x, 0)
      ..arcToPoint(Offset(size.width, corner.y), radius: corner),
    Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = color,
  );

  @override
  bool shouldRepaint(_TopEdge old) => old.color != color;
}

const maxImages = 4, maxFiles = 4;

/// Accessory keys that a phone keyboard does not expose reliably. The
/// terminal itself owns normal text input; this bar is not another editor.
class TerminalKeyBar extends StatelessWidget {
  const TerminalKeyBar({super.key, required this.enabled, required this.onKey});

  final bool enabled;
  final void Function(String data) onKey;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    label: context.uiText('Tombol terminal', 'Terminal keys'),
    child: SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        children: [
          for (final key in terminalKeys)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: KeyButton(
                key.$1,
                onTap: enabled ? () => onKey(key.$2) : null,
              ),
            ),
        ],
      ),
    ),
  );
}

class KeyButton extends StatelessWidget {
  const KeyButton(this.label, {super.key, required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(9),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModelButton extends StatelessWidget {
  const _ModelButton(this.label, {required this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = onTap == null
        ? scheme.onSurface.withValues(alpha: .5)
        : scheme.onSurface;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: color,
                  ),
                ),
              ),
              const SizedBox(width: 2),
              Icon(Icons.expand_more, size: 18, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  const _Thumb(this.image, {required this.onRemove});

  final PendingImage image;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 14),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16)),
            // A white picture still has an edge in the light theme.
            foregroundDecoration: BoxDecoration(
              border: Border.all(color: scheme.outlineVariant),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Image.memory(
              image.bytes,
              width: 72,
              height: 72,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: 72,
                height: 72,
                color: scheme.surfaceContainerHighest,
                child: const Icon(Icons.image_outlined),
              ),
            ),
          ),
          Positioned(
            top: -7,
            right: -7,
            child: Material(
              color: scheme.onSurface,
              shape: CircleBorder(
                side: BorderSide(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  width: 2,
                ),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onRemove,
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: Icon(
                    Icons.close,
                    size: 14,
                    color: scheme.surface,
                    semanticLabel: context.uiText(
                      'Hapus gambar',
                      'Remove picture',
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The full-screen terminal's keys: sticky Ctrl and Alt for the next key
/// (on this bar or the phone keyboard), Esc, Tab, arrows and Enter, and a
/// second row of common control keys that can be folded away.
class TerminalAccessoryBar extends StatelessWidget {
  const TerminalAccessoryBar({
    super.key,
    required this.enabled,
    required this.ctrl,
    required this.alt,
    required this.expanded,
    required this.onKey,
    required this.onCtrl,
    required this.onAlt,
    required this.onExpanded,
    required this.onKeyboard,
  });

  final bool enabled, ctrl, alt, expanded;

  /// Sends [data]; the page applies and then clears the sticky modifiers.
  final void Function(String data) onKey;
  final VoidCallback onCtrl, onAlt, onExpanded, onKeyboard;

  static const _keys = [
    ('Esc', '\x1b'),
    ('Tab', '\t'),
    ('←', '\x1b[D'),
    ('↑', '\x1b[A'),
    ('↓', '\x1b[B'),
    ('→', '\x1b[C'),
    ('⇧Tab', '\x1b[Z'),
    ('Enter', '\r'),
  ];

  static const _controls = [
    ('Ctrl C', '\x03'),
    ('Ctrl D', '\x04'),
    ('Ctrl L', '\x0c'),
    ('Ctrl R', '\x12'),
    ('Ctrl Z', '\x1a'),
  ];

  @override
  Widget build(BuildContext context) {
    Widget row(List<Widget> children) => SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
        children: [
          for (final child in children)
            Padding(padding: const EdgeInsets.only(right: 6), child: child),
        ],
      ),
    );
    return Semantics(
      container: true,
      label: context.uiText('Tombol terminal', 'Terminal keys'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row([
            _Sticky('Ctrl', on: ctrl, onTap: enabled ? onCtrl : null),
            _Sticky('Alt', on: alt, onTap: enabled ? onAlt : null),
            for (final key in _keys)
              KeyButton(key.$1, onTap: enabled ? () => onKey(key.$2) : null),
          ]),
          if (expanded)
            row([
              for (final key in _controls)
                KeyButton(key.$1, onTap: enabled ? () => onKey(key.$2) : null),
            ]),
          Row(
            children: [
              IconButton(
                tooltip: context.uiText('Keyboard', 'Keyboard'),
                icon: const Icon(Icons.keyboard_outlined),
                onPressed: enabled ? onKeyboard : null,
              ),
              const Spacer(),
              IconButton(
                tooltip: expanded
                    ? context.uiText('Sembunyikan tombol', 'Hide keys')
                    : context.uiText('Tombol lainnya', 'More keys'),
                icon: Icon(expanded ? Icons.expand_more : Icons.expand_less),
                onPressed: onExpanded,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Sticky extends StatelessWidget {
  const _Sticky(this.label, {required this.on, required this.onTap});
  final String label;
  final bool on;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      toggled: on,
      child: Material(
        color: on ? scheme.primary : scheme.surface,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: on ? scheme.primary : scheme.outlineVariant),
          borderRadius: BorderRadius.circular(9),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 52, minHeight: 44),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: on ? scheme.onPrimary : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
