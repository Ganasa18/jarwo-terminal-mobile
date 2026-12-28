
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/diff_widgets.dart';

class TurnCommentScreen extends StatefulWidget {
  const TurnCommentScreen({
    required this.path,
    required this.line,
    required this.number,
  });
  final String path;
  final HunkLine? line;
  final int? number;
  @override
  State<TurnCommentScreen> createState() => _TurnCommentScreenState();
}

class _TurnCommentScreenState extends State<TurnCommentScreen> {
  String comment = '';
  @override
  Widget build(BuildContext context) {
    final n = widget.number;
    final ref = n == null ? widget.path : '${widget.path}:$n';
    return Scaffold(
      appBar: AppBar(
        title: Text(
          n == null
              ? context.uiText('Komentari file', 'Comment on file')
              : context.uiText('Komentari baris $n', 'Comment on line $n'),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(ref),
            if (widget.line != null) DiffLineRow(widget.line!),
            const SizedBox(height: 16),
            TextField(
              autofocus: true,
              minLines: 3,
              maxLines: 7,
              decoration: InputDecoration(
                labelText: context.uiText('Komentar kamu', 'Your comment'),
                border: const OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => comment = v.trim()),
            ),
            DiffNote(
              context.uiText(
                'Kamu bisa mengedit draf sebelum mengirim.',
                'You can edit the draft before sending.',
              ),
            ),
            FilledButton(
              onPressed: comment.isEmpty
                  ? null
                  : () => Navigator.pop(context, '$ref\n$comment'),
              child: Text(
                context.uiText('Tambahkan ke draf chat', 'Add to chat draft'),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.uiText('Batal', 'Cancel')),
            ),
          ],
        ),
      ),
    );
  }
}
