import 'dart:async';

import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';

/// Writing a comment at the bottom of a page. The button beside it is the
/// page's own until something is written; then it sends.
class WriteBar extends StatefulWidget {
  const WriteBar({super.key, required this.onSend, this.action});
  final Future<void> Function(String text) onSend;
  final Widget? action;

  @override
  State<WriteBar> createState() => _WriteBarState();
}

class _WriteBarState extends State<WriteBar> {
  final _text = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _sending = true);
    try {
      await widget.onSend(_text.text.trim());
      _text.clear();
    } on Object catch (error) {
      // The text stays, to send again.
      if (mounted) showFailure(context, error);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: scheme.outlineVariant)),
        ),
        // Over the keyboard: the bar is not part of the page's body.
        padding: EdgeInsets.fromLTRB(
          16,
          10,
          16,
          10 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SafeArea(
          top: false,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _text,
                  enabled: !_sending,
                  minLines: 1,
                  maxLines: 5,
                  textCapitalization: TextCapitalization.sentences,
                  style: const TextStyle(fontSize: 15),
                  decoration: InputDecoration(
                    hintText: context.uiText(
                      'Tulis komentar',
                      'Write a comment',
                    ),
                    hintMaxLines: 1,
                    filled: true,
                    fillColor: scheme.surfaceContainerHigh,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    border: OutlineInputBorder(
                      borderSide: BorderSide.none,
                      borderRadius: BorderRadius.circular(23),
                    ),
                  ),
                ),
              ),
              ListenableBuilder(
                listenable: _text,
                builder: (context, _) {
                  final written = _text.text.trim().isNotEmpty;
                  if (!written && widget.action == null) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: written
                        ? FilledButton(
                            style: barButton,
                            onPressed: _sending
                                ? null
                                : () => unawaited(_send()),
                            child: BusyLabel(
                              context.uiText('Kirim', 'Send'),
                              busy: _sending,
                            ),
                          )
                        : widget.action,
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final barButton = FilledButton.styleFrom(
  minimumSize: const Size(0, 46),
  padding: const EdgeInsets.symmetric(horizontal: 20),
);

/// Asks for a text in a sheet: a comment on a line, a reply. Null: closed.
Future<String?> askText(
  BuildContext context, {
  required String title,
  required String button,
  String initial = '',
  Widget? about,
}) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) =>
      _AskText(title: title, button: button, initial: initial, about: about),
);

class _AskText extends StatefulWidget {
  const _AskText({
    required this.title,
    required this.button,
    required this.initial,
    this.about,
  });
  final String title, button, initial;
  final Widget? about;

  @override
  State<_AskText> createState() => _AskTextState();
}

class _AskTextState extends State<_AskText> {
  late final _text = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.title,
            style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
          ),
          if (widget.about != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: widget.about,
            ),
          const SizedBox(height: 12),
          NoteField(controller: _text, autofocus: true),
          const SizedBox(height: 14),
          ListenableBuilder(
            listenable: _text,
            builder: (context, _) => FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
              onPressed: _text.text.trim().isEmpty
                  ? null
                  : () => Navigator.of(context).pop(_text.text.trim()),
              child: Text(widget.button),
            ),
          ),
        ],
      ),
    ),
  );
}

class NoteField extends StatelessWidget {
  const NoteField({
    super.key,
    required this.controller,
    this.hint,
    this.autofocus = false,
    this.lines = 3,
  });
  final TextEditingController controller;
  final String? hint;
  final bool autofocus;
  final int lines;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    autofocus: autofocus,
    minLines: lines,
    maxLines: lines + 5,
    textCapitalization: TextCapitalization.sentences,
    style: const TextStyle(fontSize: 15),
    decoration: InputDecoration(
      hintText: hint ?? context.uiText('Komentar kamu', 'Your comment'),
      filled: true,
      fillColor: Theme.of(context).colorScheme.surfaceContainerHigh,
      contentPadding: const EdgeInsets.all(14),
      border: OutlineInputBorder(
        borderSide: BorderSide.none,
        borderRadius: BorderRadius.circular(14),
      ),
    ),
  );
}
