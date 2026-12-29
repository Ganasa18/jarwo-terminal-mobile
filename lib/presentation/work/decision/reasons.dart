import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// What the worker has to do differently: a ready answer, a note, or both.
class Reasons extends StatefulWidget {
  const Reasons({
    super.key,
    required this.title,
    required this.answers,
    required this.busy,
    required this.error,
    required this.onCancel,
    required this.onSend,
  });
  final String title;

  /// Without any, the note is the answer and has to be written.
  final List<String> answers;
  final bool busy;
  final String error;
  final VoidCallback onCancel;
  final ValueChanged<String> onSend;

  @override
  State<Reasons> createState() => _ReasonsState();
}

class _ReasonsState extends State<Reasons> {
  final _note = TextEditingController();
  int _picked = -1;

  static const _dark = Color(0xff1d1013);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  String get _answer => [
    if (_picked >= 0) widget.answers[_picked],
    if (_note.text.trim().isNotEmpty) _note.text.trim(),
  ].join('. ');

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l = context.interfaceLanguage;
    final ready = _answer.isNotEmpty && !widget.busy;
    final edge = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: scheme.outlineVariant),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 44, 20, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          if (widget.answers.isNotEmpty) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (i, answer) in widget.answers.indexed)
                  _chip(scheme, i, answer),
              ],
            ),
            const SizedBox(height: 14),
          ],
          TextField(
            controller: _note,
            minLines: 1,
            maxLines: 4,
            maxLength: 2000,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              counterText: '',
              hintText: widget.answers.isEmpty
                  ? l.text('Tulis arahanmu', 'Write your direction')
                  : l.text(
                      'Tambah catatan (boleh kosong)',
                      'Add a note (optional)',
                    ),
              filled: true,
              fillColor: scheme.surface.withValues(alpha: .55),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 15,
                vertical: 14,
              ),
              border: edge,
              enabledBorder: edge,
              focusedBorder: edge.copyWith(
                borderSide: const BorderSide(color: AppColors.qa),
              ),
            ),
          ),
          if (widget.error.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(widget.error, style: TextStyle(color: scheme.error)),
            ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    foregroundColor: scheme.onSurface,
                  ),
                  onPressed: widget.busy ? null : widget.onCancel,
                  child: FittedBox(child: Text(l.text('Batal', 'Cancel'))),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 220),
                  opacity: ready || widget.busy ? 1 : .38,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      backgroundColor: AppColors.qa,
                      foregroundColor: _dark,
                      disabledBackgroundColor: AppColors.qa,
                      disabledForegroundColor: _dark,
                    ),
                    onPressed: ready ? () => widget.onSend(_answer) : null,
                    child: FittedBox(
                      child: BusyLabel(
                        l.text('Kirim ke worker', 'Send to the worker'),
                        busy: widget.busy,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(ColorScheme scheme, int i, String answer) {
    final on = _picked == i;
    return Semantics(
      button: true,
      selected: on,
      child: GestureDetector(
        onTap: widget.busy ? null : () => setState(() => _picked = on ? -1 : i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            color: on ? AppColors.qa : AppColors.qa.withValues(alpha: 0),
            border: Border.all(color: on ? AppColors.qa : scheme.outline),
          ),
          child: Text(
            answer,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: on ? _dark : scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
