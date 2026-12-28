import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/infrastructure/services/file_transfer_service.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/file_card.dart';

class PendingImage {
  const PendingImage(this.name, this.mime, this.bytes);

  final String name, mime;
  final Uint8List bytes;
}

const terminalKeys = [
  ('Esc', '\x1b'),
  ('Tab', '\t'),
  ('↑', '\x1b[A'),
  ('↓', '\x1b[B'),
  ('Ctrl C', '\x03'),
  ('⇧Tab', '\x1b[Z'),
  ('Enter', '\r'),
];

/// The message box, laid out like Claude Code's: attachments and text on
/// top; below them +, the model picker, and one round button that sends, or
/// interrupts the agent while it works.
class Composer extends StatelessWidget {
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
    required this.chips,
    required this.model,
    required this.onModel,
    required this.showKeys,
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
  final bool enabled, sending, busy, showKeys;
  final List<String> chips;
  final String model;
  final VoidCallback? onModel;
  final VoidCallback onAdd, onSend, onInterrupt, onChanged;
  final void Function(int index) onRemoveImage;
  final void Function(PendingFile file)? onRemoveFile;
  final void Function(String data) onKey;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasMessage =
        controller.text.trim().isNotEmpty ||
        images.isNotEmpty ||
        files.isNotEmpty;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (chips.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (final chip in chips) _Chip(chip)],
            ),
          ),
        Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: scheme.surface,
            border: Border.all(
              color: top == null
                  ? scheme.outlineVariant
                  : scheme.outline.withValues(alpha: .55),
            ),
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (top case final top?) ...[
                top,
                Divider(height: 1, color: scheme.outlineVariant),
              ],
              const SizedBox(height: 6),
              if (images.isNotEmpty)
                SizedBox(
                  height: 76,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
                    children: [
                      for (var i = 0; i < images.length; i++)
                        _Thumb(
                          images[i],
                          onRemove: sending ? null : () => onRemoveImage(i),
                        ),
                      if (images.length < maxImages)
                        _AddTile(onTap: enabled && !sending ? onAdd : null),
                    ],
                  ),
                ),
              if (files.isNotEmpty)
                SizedBox(
                  width: double.infinity,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(10, 4, 2, 0),
                    child: Row(
                      children: [
                        for (final file in files)
                          FileChip(
                            file,
                            key: ObjectKey(file),
                            onRemove: sending
                                ? null
                                : () => onRemoveFile?.call(file),
                          ),
                      ],
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
                child: TextField(
                  controller: controller,
                  focusNode: focus,
                  enabled: enabled && !sending,
                  minLines: 1,
                  maxLines: 6,
                  textCapitalization: TextCapitalization.sentences,
                  onChanged: (_) => onChanged(),
                  style: const TextStyle(fontSize: 16),
                  // Theme sets filled + enabledBorder globally; the box
                  // already draws the outline, so strip them here.
                  decoration:
                      InputDecoration.collapsed(
                        hintText: hint,
                        filled: false,
                      ).copyWith(
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                      ),
                ),
              ),
              Row(
                children: [
                  const SizedBox(width: 6),
                  IconButton.filledTonal(
                    tooltip: context.uiText(
                      'Tambahkan ke pesan',
                      'Add to message',
                    ),
                    onPressed: enabled && !sending ? onAdd : null,
                    icon: const Icon(Icons.add, size: 24),
                  ),
                  if (model.isNotEmpty || onModel != null) ...[
                    const SizedBox(width: 6),
                    // Takes all that is left: send stays at the right edge.
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _ModelButton(
                          model.isEmpty ? 'Model' : model,
                          onTap: onModel,
                        ),
                      ),
                    ),
                  ] else
                    const Spacer(),
                  Padding(
                    padding: const EdgeInsets.all(3),
                    child: hasMessage || !busy
                        ? IconButton.filled(
                            tooltip: context.uiText('Kirim', 'Send'),
                            onPressed: enabled && hasMessage && !sending
                                ? onSend
                                : null,
                            icon: sending
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.arrow_upward),
                          )
                        : IconButton.filledTonal(
                            tooltip: context.uiText(
                              'Interupsi agen (Esc)',
                              'Interrupt agent (Esc)',
                            ),
                            onPressed: enabled ? onInterrupt : null,
                            icon: const Icon(Icons.stop_rounded),
                          ),
                  ),
                  const SizedBox(width: 6),
                ],
              ),
              const SizedBox(height: 6),
            ],
          ),
        ),
        if (showKeys) TerminalKeyBar(enabled: enabled, onKey: onKey),
      ],
    );
  }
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

class _Chip extends StatelessWidget {
  const _Chip(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant),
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
      color: scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, color: color),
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
      padding: const EdgeInsets.only(right: 10),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(
              image.bytes,
              width: 58,
              height: 58,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                width: 58,
                height: 58,
                color: scheme.surfaceContainerHighest,
                child: const Icon(Icons.image_outlined),
              ),
            ),
          ),
          Positioned(
            top: -7,
            right: -7,
            child: Material(
              color: scheme.surfaceContainerHighest,
              shape: CircleBorder(
                side: BorderSide(color: scheme.outlineVariant),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onRemove,
                child: const Padding(
                  padding: EdgeInsets.all(3),
                  child: Icon(Icons.close, size: 14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          border: Border.all(color: scheme.outlineVariant, width: 1.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(Icons.add, color: scheme.onSurfaceVariant),
      ),
    );
  }
}

/// The + sheet: only what can go with the message. Terminal keys have their
/// own bar, and the title opens the other views.
Future<void> showAddSheet(
  BuildContext context, {
  required bool canAttach,
  required bool canAttachFiles,
  required String note,
  required void Function(String method) onImage,
  required VoidCallback onFile,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (sheetContext) {
    Widget tile(IconData icon, String label, VoidCallback? action) => Expanded(
      child: _Tile(
        icon,
        label,
        onTap: action == null
            ? null
            : () {
                Navigator.pop(sheetContext);
                action();
              },
      ),
    );
    VoidCallback? image(String method) =>
        canAttach ? () => onImage(method) : null;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
              child: Text(
                sheetContext.uiText('Tambahkan ke pesan', 'Add to message'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Row(
              children: [
                tile(
                  Icons.photo_camera_outlined,
                  sheetContext.uiText('Kamera', 'Camera'),
                  image('takePhoto'),
                ),
                const SizedBox(width: 8),
                tile(
                  Icons.photo_library_outlined,
                  sheetContext.uiText('Galeri', 'Gallery'),
                  image('pickImages'),
                ),
                const SizedBox(width: 8),
                tile(
                  Icons.insert_drive_file_outlined,
                  sheetContext.uiText('File', 'File'),
                  canAttachFiles ? onFile : null,
                ),
                const SizedBox(width: 8),
                tile(
                  Icons.content_paste_outlined,
                  sheetContext.uiText('Tempel', 'Paste'),
                  image('pasteImage'),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 14, 4, 0),
              child: Text(
                note,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.4,
                  color: Theme.of(sheetContext).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  },
);

class _Tile extends StatelessWidget {
  const _Tile(this.icon, this.label, {required this.onTap});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = onTap == null
        ? scheme.onSurface.withValues(alpha: .38)
        : scheme.onSurface;
    return Material(
      color: scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Icon(icon, color: color),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, color: color),
              ),
            ],
          ),
        ),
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
