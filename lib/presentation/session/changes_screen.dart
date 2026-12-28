import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/main_header.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/routing/route.dart';
import 'package:jarwo_terminal_mobile/core/components/widgets.dart';
import 'package:jarwo_terminal_mobile/theme/app_theme.dart';

part 'turn_review.dart';
part 'turn_restore.dart';

class _FileDiff {
  bool loading = true, binary = false, truncated = false;
  String? error;
  List<DiffHunk> hunks = const [];
  int get added => hunks.fold(0, (sum, h) => sum + h.added);
  int get removed => hunks.fold(0, (sum, h) => sum + h.removed);
}

/// The session folder's working-tree changes as unified diffs. Each file's
/// diff is fetched only when it is opened; counts show only for complete
/// diffs. Read-only: nothing here changes the repository.
class ChangesPage extends StatefulWidget {
  const ChangesPage({super.key, required this.sessionId, this.onDraft});
  final String sessionId;

  /// Puts a request about [path] into the session's composer (Chat).
  final void Function(String? path, bool proceed)? onDraft;

  @override
  State<ChangesPage> createState() => _ChangesPageState();
}

class _ChangesPageState extends State<ChangesPage> {
  List<(String, String, String)> _files = const [];
  bool _loading = true;
  String? _error;
  final _diffs = <String, _FileDiff>{};
  final _open = <String>{};
  final _closedHunks = <String>{};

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
      final data = await context.read<TerminalCubit>().request('files', {
        'id': widget.sessionId,
      });
      final rows = data['changes'] as List? ?? const [];
      if (!mounted) return;
      setState(() {
        _files = [
          for (final row in rows)
            if (row is Json && row['path'] is String)
              (text(row, 'path'), text(row, 'status'), text(row, 'old_path'))
            else if (row is List && row.length >= 2)
              ('${row[0]}', '${row[1]}', ''),
        ];
        _diffs.clear();
      });
    } on Object catch (error) {
      if (mounted) setState(() => _error = uiErrorText(context, error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggle(String path) async {
    if (!_open.add(path)) {
      setState(() => _open.remove(path));
      return;
    }
    setState(() {});
    final existing = _diffs[path];
    if (existing != null && existing.error == null) return;
    final diff = _diffs[path] = _FileDiff();
    try {
      final data = await context.read<TerminalCubit>().request('file_diff', {
        'id': widget.sessionId,
        'path': path,
      });
      diff
        ..binary = data['binary'] == true
        ..truncated = data['truncated'] == true
        ..hunks = parseHunks(text(data, 'patch'));
    } on Object catch (error) {
      if (mounted) diff.error = uiErrorText(context, error);
    } finally {
      diff.loading = false;
      if (mounted) setState(() {});
    }
  }

  void _discuss() {
    final draft = widget.onDraft;
    Navigator.of(context).pop();
    if (draft != null) {
      draft(null, false);
    } else {
      AppRoutes.openSession(context, widget.sessionId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TerminalCubit>().state;
    final session = state.session(widget.sessionId);
    final canDiff = state.capabilities.contains('file_diff');
    final rows = _rows(canDiff);
    final complete =
        _files.isNotEmpty &&
        _files.every((f) {
          final d = _diffs[f.$1];
          return d != null && !d.loading && d.error == null && !d.truncated;
        });
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: ShellTitle(
          title: context.uiText('Perubahan', 'Changes'),
          subtitle: [
            if (session != null && session.projectName.isNotEmpty)
              session.projectName,
            connectionText(context, state),
          ].join(' / '),
          connected: state.connected,
        ),
        actions: [
          IconButton(
            tooltip: context.uiText('Muat ulang', 'Reload'),
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : () => unawaited(_load()),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            ConnectionBanner(state),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? _Problem(message: _error!, onRetry: _load)
                  : _files.isEmpty
                  ? EmptyMessage(
                      context.uiText(
                        'Tidak ada perubahan file Git.',
                        'No Git file changes.',
                      ),
                      icon: Icons.task_alt,
                    )
                  : ListView.builder(
                      itemCount: rows.length + 1,
                      itemBuilder: (context, i) => i == 0
                          ? _Summary(
                              title: session == null
                                  ? ''
                                  : state.sessionTitle(session, english: context.english),
                              files: _files.length,
                              added: complete
                                  ? _files.fold<int>(
                                      0,
                                      (s, f) => s + _diffs[f.$1]!.added,
                                    )
                                  : null,
                              removed: complete
                                  ? _files.fold<int>(
                                      0,
                                      (s, f) => s + _diffs[f.$1]!.removed,
                                    )
                                  : null,
                            )
                          : rows[i - 1],
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 18,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.uiText(
                            'Perubahan mencakup semua edit di workspace ini, bukan hanya dari agen ini.',
                            'Changes include all edits in this workspace, not only this agent’s.',
                          ),
                          style: TextStyle(
                            fontSize: 13,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: _discuss,
                    icon: const Icon(Icons.chat_bubble_outline),
                    label: Text(
                      context.uiText('Bahas di chat', 'Discuss in chat'),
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

  /// Files, then the open files' hunks and lines, as one lazy list.
  List<Widget> _rows(bool canDiff) {
    final rows = <Widget>[];
    for (final (path, status, oldPath) in _files) {
      final diff = _diffs[path];
      final open = _open.contains(path);
      final complete =
          diff != null &&
          !diff.loading &&
          diff.error == null &&
          !diff.truncated;
      rows.add(
        _FileRow(
          path: path,
          status: status,
          oldPath: oldPath,
          open: open,
          added: complete ? diff.added : null,
          removed: complete ? diff.removed : null,
          onTap: canDiff ? () => unawaited(_toggle(path)) : null,
        ),
      );
      if (!open || diff == null) continue;
      if (diff.loading) {
        rows.add(
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          ),
        );
        continue;
      }
      if (diff.error != null) {
        rows.add(_Note(diff.error!));
        continue;
      }
      if (diff.binary) {
        rows.add(
          _Note(
            context.uiText(
              'File biner. Diff teks tidak tersedia.',
              'This is a binary file. A text diff is unavailable.',
            ),
          ),
        );
        continue;
      }
      if (diff.hunks.isEmpty) {
        rows.add(
          _Note(
            context.uiText(
              'Tidak ada diff teks yang bisa ditampilkan.',
              'No text diff to display.',
            ),
          ),
        );
      }
      for (final (i, hunk) in diff.hunks.indexed) {
        final key = '$path#$i';
        // The first hunk opens with its file; the rest wait for a tap.
        final hunkOpen = i == 0
            ? !_closedHunks.contains(key)
            : _closedHunks.contains(key);
        rows.add(
          _HunkHeader(
            header: hunk.header,
            open: hunkOpen,
            onTap: () => setState(() {
              if (!_closedHunks.remove(key)) _closedHunks.add(key);
            }),
          ),
        );
        if (hunkOpen) {
          for (final line in hunk.lines) {
            rows.add(_Line(line));
          }
        }
      }
      if (diff.truncated) {
        rows.add(
          _Note(
            context.uiText(
              'Diff terlalu besar; hanya sebagian ditampilkan. Tinjau lengkap di PC.',
              'Showing part of the diff. Review the full diff on the PC.',
            ),
          ),
        );
      }
      if (widget.onDraft != null) {
        rows.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: OutlinedButton(
              onPressed: () {
                Navigator.of(context).pop();
                widget.onDraft!(path, false);
              },
              child: Text(
                context.uiText(
                  'Minta ubah file ini…',
                  'Request changes to this file…',
                ),
              ),
            ),
          ),
        );
      }
    }
    return rows;
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.title,
    required this.files,
    this.added,
    this.removed,
  });
  final String title;
  final int files;
  final int? added, removed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title.isNotEmpty && title != 'Terminal')
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: Text(
                  context.uiText(
                    '$files file berubah',
                    '$files changed ${files == 1 ? 'file' : 'files'}',
                  ),
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              ),
              if (added != null && removed != null) _Counts(added!, removed!),
            ],
          ),
        ],
      ),
    );
  }
}

class _Counts extends StatelessWidget {
  const _Counts(this.added, this.removed);
  final int added, removed;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: '+$added',
          style: const TextStyle(color: JarwoColors.done),
        ),
        const TextSpan(text: '  '),
        TextSpan(
          text: '−$removed',
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ],
    ),
    style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
  );
}

class _FileRow extends StatelessWidget {
  const _FileRow({
    required this.path,
    required this.status,
    required this.oldPath,
    required this.open,
    required this.onTap,
    this.added,
    this.removed,
  });
  final String path, status, oldPath;
  final bool open;
  final VoidCallback? onTap;
  final int? added, removed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final name = path.split('/').last;
    final folder = path.length > name.length
        ? path.substring(0, path.length - name.length - 1)
        : '';
    return Semantics(
      expanded: open,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.fromLTRB(12, 10, 16, 10),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
          ),
          child: Row(
            children: [
              Icon(
                onTap == null
                    ? Icons.insert_drive_file_outlined
                    : open
                    ? Icons.expand_more
                    : Icons.chevron_right,
                color: scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (folder.isNotEmpty || oldPath.isNotEmpty)
                      Text(
                        oldPath.isNotEmpty
                            ? context.uiText('Dari $oldPath', 'From $oldPath')
                            : folder,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (added != null && removed != null)
                _Counts(added!, removed!)
              else
                Text(
                  status,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HunkHeader extends StatelessWidget {
  const _HunkHeader({
    required this.header,
    required this.open,
    required this.onTap,
  });
  final String header;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      expanded: open,
      child: Material(
        color: scheme.secondaryContainer.withValues(alpha: .6),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 16, 12),
            child: Row(
              children: [
                Icon(open ? Icons.expand_more : Icons.chevron_right, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    header,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.line);
  final HunkLine line;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final (background, foreground) = switch (line.mark) {
      '+' => (
        JarwoColors.done.withValues(alpha: dark ? .16 : .2),
        dark ? const Color(0xffa8d5b8) : const Color(0xff1f5c38),
      ),
      '-' => (
        scheme.error.withValues(alpha: dark ? .18 : .12),
        dark ? const Color(0xfff0a8a8) : const Color(0xff8c1d1d),
      ),
      _ => (Colors.transparent, scheme.onSurface),
    };
    final number = line.mark == '-' ? line.oldNo : line.newNo;
    const mono = TextStyle(fontFamily: 'monospace', fontSize: 13, height: 1.4);
    return Container(
      color: background,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 40,
            child: Text(
              number == 0 ? '' : '$number',
              textAlign: TextAlign.end,
              style: mono.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 12,
            child: Text(
              line.mark == ' ' || line.mark == r'\' ? '' : line.mark,
              style: mono.copyWith(color: foreground),
            ),
          ),
          Expanded(
            child: Text(
              line.text,
              semanticsLabel:
                  switch (line.mark) {
                    '+' => context.uiText('Ditambah: ', 'Added: '),
                    '-' => context.uiText('Dihapus: ', 'Removed: '),
                    _ => '',
                  } +
                  line.text,
              style: mono.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
    child: Text(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );
}

class _Problem extends StatelessWidget {
  const _Problem({required this.message, required this.onRetry});
  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => unawaited(onRetry()),
            child: Text(context.uiText('Coba lagi', 'Try again')),
          ),
        ],
      ),
    ),
  );
}
