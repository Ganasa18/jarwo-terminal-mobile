import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';

import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/routing/route.dart';
import 'package:jarwo_terminal_mobile/core/components/code/code_view.dart';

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
            builders: {'pre': MarkdownCodeBuilder()},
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

class SessionFiles extends StatelessWidget {
  const SessionFiles({
    super.key,
    required this.sessionId,
    required this.changes,
    required this.canDiff,
    required this.onDraft,
  });
  final String sessionId;
  final List changes;
  final bool canDiff;
  final void Function(String? path, bool proceed) onDraft;

  @override
  Widget build(BuildContext context) {
    if (changes.isEmpty)
      return Center(
        child: Text(
          context.uiText(
            'Tidak ada perubahan file Git.',
            'No Git file changes.',
          ),
        ),
      );
    return ListView(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 6),
          child: Text(
            context.uiText(
              'Perubahan working tree di PC',
              'Working tree changes on the PC',
            ),
            style: const TextStyle(fontSize: 12),
          ),
        ),
        for (final row in changes)
          if (row is Json && row['path'] is String ||
              row is List && row.length >= 2)
            Builder(
              builder: (context) {
                final path = row is Json ? text(row, 'path') : '${row[0]}';
                final status = row is Json ? text(row, 'status') : '${row[1]}';
                final oldPath = row is Json ? text(row, 'old_path') : '';
                return ListTile(
                  leading: const Icon(Icons.insert_drive_file_outlined),
                  title: Text(
                    path,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 12,
                    ),
                  ),
                  subtitle: oldPath.isNotEmpty
                      ? Text(context.uiText('Dari $oldPath', 'From $oldPath'))
                      : null,
                  trailing: Text(status),
                  onTap: !canDiff
                      ? null
                      : () {
                          final client = context.read<TerminalCubit>();
                          unawaited(
                            Navigator.of(context).push<void>(
                              AppRoutes.sessionDiff(
                                (_) => BlocProvider.value(
                                  value: client,
                                  child: _FileDiff(
                                    sessionId: sessionId,
                                    path: path,
                                    onDraft: onDraft,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                );
              },
            ),
      ],
    );
  }
}

class _FileDiff extends StatefulWidget {
  const _FileDiff({
    required this.sessionId,
    required this.path,
    required this.onDraft,
  });
  final String sessionId, path;
  final void Function(String? path, bool proceed) onDraft;
  @override
  State<_FileDiff> createState() => _FileDiffState();
}

class _FileDiffState extends State<_FileDiff> {
  Json? _data;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await context.read<TerminalCubit>().request('file_diff', {
        'id': widget.sessionId,
        'path': widget.path,
      });
      if (mounted) setState(() => _data = data);
    } on Object catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _draft(bool proceed) {
    Navigator.of(context).pop();
    widget.onDraft(widget.path, proceed);
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final lines = diffLines(data == null ? '' : text(data, 'patch'));
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.path, style: const TextStyle(fontSize: 14)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text(_error!),
                          ),
                          TextButton(
                            onPressed: () => unawaited(_load()),
                            child: Text(
                              context.uiText('Coba lagi', 'Try again'),
                            ),
                          ),
                        ],
                      ),
                    )
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (data?['binary'] == true)
                            Text(
                              context.uiText(
                                'File biner. Diff teks tidak tersedia.',
                                'This is a binary file. A text diff is unavailable.',
                              ),
                            )
                          else if (lines.isEmpty)
                            Text(
                              context.uiText(
                                'Tidak ada diff teks yang bisa ditampilkan.',
                                'No text diff to display.',
                              ),
                            )
                          else
                            SelectionArea(
                              child: CodeBlock(
                                lines.map((l) => l.text).join('\n'),
                                marks: lines.map((l) => l.mark).toList(),
                                language: languageOf(widget.path),
                                numbers: false,
                              ),
                            ),
                          if (data?['truncated'] == true)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: Text(
                                context.uiText(
                                  'Diff terlalu besar; hanya sebagian ditampilkan. Tinjau lengkap di PC.',
                                  'Showing part of the diff. Review the full diff on the PC.',
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
            if (!_loading && _error == null)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _draft(false),
                        child: Text(
                          context.uiText('Minta ubah…', 'Request changes…'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => _draft(true),
                        child: Text(
                          context.uiText('Oke, lanjut', 'Looks good, continue'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
