import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:jarwo_terminal_mobile/core/components/code/code_view.dart';
import 'package:jarwo_terminal_mobile/core/components/table/markdown_table.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';

class SessionSummary extends StatelessWidget {
  const SessionSummary({
    super.key,
    required this.tasks,
    this.markdown = '',
    this.loading = false,
    this.error,
    this.onRetry,
    this.truncated = false,
  });
  final List<SessionTask> tasks;
  final String markdown;
  final bool loading;
  final bool truncated;
  final String? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => SelectionArea(
    child: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (tasks.isNotEmpty) ...[
          Text(
            '${context.uiText('Tugas', 'Tasks')} · '
            '${tasks.where((t) => t.done).length}/${tasks.length}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          for (final task in tasks)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    switch (task.status) {
                      TaskStatus.completed => Icons.check_circle_outline,
                      TaskStatus.running => Icons.timelapse,
                      TaskStatus.pending => Icons.radio_button_unchecked,
                    },
                    size: 20,
                    semanticLabel: switch (task.status) {
                      TaskStatus.completed => context.uiText(
                        'Selesai',
                        'Completed',
                      ),
                      TaskStatus.running => context.uiText(
                        'Berjalan',
                        'In progress',
                      ),
                      TaskStatus.pending => context.uiText(
                        'Belum dimulai',
                        'Not started',
                      ),
                    },
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      task.title,
                      style: TextStyle(
                        decoration: task.done
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 20),
        ],
        if (loading) const Center(child: CircularProgressIndicator()),
        if (error != null) ...[
          Text(error!),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: Text(context.uiText('Coba lagi', 'Try again')),
            ),
        ],
        if (truncated)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              context.uiText(
                'Ringkasan terlalu panjang; sebagian ditampilkan. Lihat lengkap di PC.',
                'Showing part of the summary. Read the full summary on the PC.',
              ),
            ),
          ),
        if (markdown.isNotEmpty)
          MarkdownBody(
            data: markdown,
            blockSyntaxes: MarkdownTables.syntaxes,
            builders: {
              'pre': MarkdownCodeBuilder(),
              ...MarkdownTables.builder(
                MarkdownStyleSheet.fromTheme(Theme.of(context)),
              ),
            },
            imageBuilder: (uri, title, alt) =>
                Text(alt ?? context.uiText('[gambar]', '[image]')),
          ),
        if (tasks.isEmpty && markdown.isEmpty && !loading && error == null)
          Text(
            context.uiText(
              'Belum ada ringkasan atau daftar tugas dari agen.',
              'The agent has not provided a summary or task list yet.',
            ),
          ),
      ],
    ),
  );
}
