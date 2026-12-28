import 'dart:async';

import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/bloc/github/pull_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/domain/models/github/github.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/github/widgets/github_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/github/widgets/write_bar.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/diff_widgets.dart';

/// The comments on one line, with a reply and "solved". A solved one is one
/// line until it is pressed.
class ThreadRows extends StatefulWidget {
  const ThreadRows({
    super.key,
    required this.thread,
    required this.pull,
    this.onOpen,
  });
  final GithubThread thread;
  final PullCubit pull;

  /// Shows the line above the first comment, and goes to its file. Null
  /// where the comments already stand under their line.
  final VoidCallback? onOpen;

  @override
  State<ThreadRows> createState() => _ThreadRowsState();
}

class _ThreadRowsState extends State<ThreadRows> {
  bool _open = false;

  Future<void> _do(Future<void> Function() what) async {
    try {
      await what();
    } on Object catch (error) {
      if (mounted) showFailure(context, error);
    }
  }

  Future<void> _reply() async {
    final text = await askText(
      context,
      title: context.uiText('Balas', 'Reply'),
      button: context.uiText('Kirim', 'Send'),
    );
    if (text != null) await _do(() => widget.pull.reply(widget.thread, text));
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.thread;
    final l = context.interfaceLanguage;
    if (t.solved && !_open) {
      final name = t.path.split('/').last;
      return PlainRow(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        leading: Icon(
          Icons.check,
          size: 22,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        title: l.text('Komentar sudah selesai', 'Solved comment'),
        titleStyle: const TextStyle(fontSize: 15),
        detail: t.line == null
            ? name
            : l.text('$name baris ${t.line}', '$name line ${t.line}'),
        trailing: const Icon(Icons.expand_more, size: 22),
        onTap: () => setState(() => _open = true),
      );
    }
    final style = TextButton.styleFrom(
      foregroundColor: Theme.of(context).colorScheme.onSurface,
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 8),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, c) in t.comments.indexed) ...[
          if (i > 0) const Divider(height: 1),
          SaidRow.of(
            c,
            above: i == 0 && widget.onOpen != null
                ? _Line(t, widget.onOpen!)
                : null,
          ),
        ],
        Padding(
          // Under the text; the buttons bring their own margin.
          padding: EdgeInsets.only(left: widget.onOpen == null ? 0 : 34),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            children: [
              TextButton(
                style: style,
                onPressed: () => unawaited(_reply()),
                child: Text(l.text('Balas', 'Reply')),
              ),
              if (t.canSolve || t.solved)
                TextButton(
                  style: style,
                  onPressed: () => unawaited(
                    _do(() => widget.pull.solve(t, solved: !t.solved)),
                  ),
                  child: Text(
                    t.solved
                        ? l.text('Buka lagi', 'Reopen')
                        : l.text('Tandai selesai', 'Mark as solved'),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The file and the line it is about.
class _Line extends StatelessWidget {
  const _Line(this.thread, this.onOpen);
  final GithubThread thread;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final line = parseHunks(thread.hunk).lastOrNull?.lines.lastOrNull;
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 8),
      child: Material(
        color: Colors.transparent,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(10),
        ),
        child: InkWell(
          onTap: onOpen,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                child: Text(
                  thread.path.split('/').last,
                  style: rowDetail(context).copyWith(fontSize: 13),
                ),
              ),
              if (line != null) DiffLineRow(line),
              const SizedBox(height: 4),
            ],
          ),
        ),
      ),
    );
  }
}
