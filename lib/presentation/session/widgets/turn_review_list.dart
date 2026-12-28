import 'dart:async';

import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/turn_comment_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/session/turn_restore_screen.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/diff_widgets.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/turn_reviews.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

class TurnReviewList extends StatefulWidget {
  const TurnReviewList({super.key, required this.turn, this.inline = false});
  final ReviewTurn turn;
  final bool inline;
  @override
  State<TurnReviewList> createState() => _TurnReviewListState();
}

class _TurnReviewListState extends State<TurnReviewList> {
  ReviewTurn get turn => widget.turn;
  bool workspace = false,
      onlyNew = false,
      loading = false,
      failed = false,
      searching = false;
  String query = '';
  List<Json> local = [];
  final localSeen = <String>{};
  final scroll = ScrollController();
  final patches = <String, Future<Json>>{};
  String? opened;
  Set<String> get seen => workspace ? localSeen : turn.reviewed;
  List<Json> get files => workspace ? local : turn.files;
  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Future<void> _workspace() async {
    setState(() {
      workspace = true;
      loading = true;
      failed = false;
      opened = null;
      onlyNew = false;
      query = '';
      searching = false;
      patches.clear();
      localSeen.clear();
    });
    try {
      final r = await turn.call('files');
      if (mounted) local = objects(r['changes']);
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> _detail() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TurnReviewList(turn: turn, key: ValueKey(turn.key)),
      ),
    );
  }

  Future<void> _restore([Json? file]) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => TurnRestoreScreen(turn: turn, initial: file),
      ),
    );
    if (changed == true && mounted && !widget.inline) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _comment(Json f, [HunkLine? line]) async {
    final path = text(f, 'path');
    final no = line == null
        ? null
        : line.mark == '-'
        ? line.oldNo
        : line.newNo;
    final report = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => TurnCommentScreen(path: path, line: line, number: no),
      ),
    );
    if (report == null || !mounted) return;
    turn.feed.draft(report);
    if (!widget.inline) Navigator.pop(context);
  }

  void _mark(String path) {
    if (workspace) {
      if (!localSeen.add(path)) localSeen.remove(path);
    } else {
      turn.mark(path);
    }
    setState(() {
      if (onlyNew) opened = null;
    });
  }

  void _open(String path) {
    setState(() => opened = opened == path ? null : path);
  }

  Widget _patch(Json f) {
    final path = text(f, 'path');
    final cacheKey = workspace ? 'git/$path' : 'turn/$path';
    final future = patches.putIfAbsent(
      cacheKey,
      () => workspace
          ? turn.call('file_diff', {'path': path})
          : turn.call('turn_diff', {'index': f['index']}),
    );
    return FutureBuilder<Json>(
      future: future,
      builder: (c, s) {
        if (s.connectionState != ConnectionState.done) {
          return const LinearProgressIndicator();
        }
        if (s.hasError) {
          return TextButton(
            onPressed: () => setState(() => patches.remove(cacheKey)),
            child: Text(
              c.uiText('Gagal memuat. Coba lagi', 'Could not load. Retry'),
            ),
          );
        }
        final data = s.data!;
        final hunks = parseHunks(text(data, 'patch'));
        final lines = <Widget>[];
        for (final h in hunks) {
          lines.add(DiffNote(h.header));
          for (final l in h.lines) {
            lines.add(InkWell(onTap: () => _comment(f, l), child: DiffLineRow(l)));
          }
        }
        final done = seen.contains(path);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (lines.isEmpty)
              DiffNote(
                data['binary'] == true
                    ? c.uiText('File biner', 'Binary file')
                    : c.uiText('Tidak ada perbedaan teks', 'No text diff'),
              ),
            if (lines.isNotEmpty)
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: widget.inline ? 240 : 390,
                ),
                child: ListView.builder(
                  primary: false,
                  shrinkWrap: true,
                  itemCount: lines.length,
                  itemBuilder: (_, i) => lines[i],
                ),
              ),
            if (data['truncated'] == true)
              DiffNote(
                c.uiText(
                  'Diff dipotong. Buka di PC untuk melihat seluruhnya.',
                  'Diff truncated. Open on PC for the full file.',
                ),
              ),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.add_comment_outlined, size: 17),
                  label: Text(c.uiText('Komentari', 'Comment')),
                  onPressed: () => _comment(f),
                ),
                TextButton.icon(
                  icon: Icon(
                    done ? Icons.check_circle : Icons.circle_outlined,
                    size: 17,
                  ),
                  label: Text(
                    done
                        ? c.uiText('Ditinjau', 'Reviewed')
                        : c.uiText('Tandai ditinjau', 'Mark as reviewed'),
                  ),
                  onPressed: () => _mark(path),
                ),
              ],
            ),
            if (!workspace && !widget.inline && f['can_restore'] == true)
              TextButton.icon(
                icon: const Icon(Icons.restore),
                label: Text(c.uiText('Pulihkan file', 'Restore file')),
                onPressed: () => _restore(f),
              ),
          ],
        );
      },
    );
  }

  Widget _file(Json f) {
    final path = text(f, 'path');
    final split = path.lastIndexOf('/');
    final done = seen.contains(path);
    final expanded = opened == path;
    return Column(
      key: _keyFor(path),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => _open(path),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Icon(
                  f['restored'] == true
                      ? Icons.restore
                      : done
                      ? Icons.check_circle_outline
                      : Icons.insert_drive_file_outlined,
                  size: 18,
                  color: done ? AppColors.done : null,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        path.substring(split + 1),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        split < 0
                            ? context.uiText('Akar proyek', 'Project root')
                            : path.substring(0, split),
                        style: Theme.of(context).textTheme.bodySmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                if (f['restored'] == true)
                  Text(context.uiText('Dipulihkan', 'Restored'))
                else if (f['add'] != null)
                  DiffCounts(number(f, 'add'), number(f, 'del'))
                else
                  Text(text(f, 'status')),
                Icon(
                  expanded ? Icons.expand_less : Icons.expand_more,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
        if (expanded) _patch(f),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: turn,
    builder: (c, _) {
      final all = files;
      final done = all.where((f) => seen.contains(f['path'])).length;
      final matches = all
          .where(
            (f) => text(f, 'path').toLowerCase().contains(query.toLowerCase()),
          )
          .toList();
      final next = matches.where((f) => !seen.contains(f['path'])).toList();
      final list = onlyNew ? next : matches;
      final inline = widget.inline;
      final n = all.length;
      final complete = n > 0 && done == n;
      final header = Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    complete
                        ? c.uiText('Semua file ditinjau', 'All files reviewed')
                        : c.uiText(
                            '$n file berubah',
                            n == 1 ? '1 file changed' : '$n files changed',
                          ),
                    style: Theme.of(c).textTheme.titleLarge,
                  ),
                ),
                if (all.every((e) => e['add'] != null))
                  DiffCounts(
                    all.fold<int>(0, (a, f) => a + number(f, 'add')),
                    all.fold<int>(0, (a, f) => a + number(f, 'del')),
                  ),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    [
                      if (inline) c.uiText('Giliran ini', 'This turn'),
                      c.uiText(
                        '$done dari $n ditinjau',
                        '$done of $n reviewed',
                      ),
                    ].join(' · '),
                    style: Theme.of(c).textTheme.bodySmall,
                  ),
                ),
                if (!inline)
                  TextButton.icon(
                    icon: Icon(
                      onlyNew ? Icons.check : Icons.filter_list,
                      size: 18,
                    ),
                    label: Text(c.uiText('Belum ditinjau', 'Unreviewed')),
                    onPressed: () => setState(() => onlyNew = !onlyNew),
                  ),
              ],
            ),
            if (!inline && n > 0)
              LinearProgressIndicator(value: done / n, color: AppColors.done),
          ],
        ),
      );
      final card = Card(
        clipBehavior: Clip.antiAlias,
        margin: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (inline) header,
            for (final f in inline ? list.take(4) : list) ...[
              const Divider(height: 1),
              _file(f),
            ],
            if (inline) ...[
              const Divider(height: 1),
              TextButton.icon(
                onPressed: _detail,
                icon: const Icon(Icons.open_in_new, size: 16),
                label: Text(
                  c.uiText('Lihat semua perubahan', 'View all changes'),
                ),
              ),
            ],
          ],
        ),
      );
      if (inline) return card;
      final pending = turn.files.where((e) => e['restored'] != true);
      return Scaffold(
        appBar: AppBar(
          title: Text(c.uiText('Perubahan', 'Changes')),
          actions: [
            IconButton(
              tooltip: c.uiText('Cari file', 'Search files'),
              icon: const Icon(Icons.search),
              onPressed: () => setState(() {
                searching = !searching;
                query = '';
              }),
            ),
            if (workspace)
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: c.uiText('Muat ulang', 'Refresh'),
                onPressed: loading ? null : _workspace,
              )
            else if (pending.any((e) => e['can_restore'] == true))
              IconButton(
                tooltip: c.uiText('Opsi pemulihan', 'Restore options'),
                onPressed: () => _restore(),
                icon: const Icon(Icons.more_horiz),
              ),
          ],
        ),
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SegmentedButton<bool>(
                  expandedInsets: EdgeInsets.zero,
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: false,
                      label: Text(c.uiText('Giliran ini', 'This turn')),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text(c.uiText('Ruang kerja', 'Workspace')),
                    ),
                  ],
                  selected: {workspace},
                  onSelectionChanged: loading
                      ? null
                      : (s) {
                          if (s.first) {
                            _workspace();
                          } else {
                            setState(() {
                              workspace = false;
                              onlyNew = false;
                              opened = null;
                              searching = false;
                              query = '';
                            });
                          }
                        },
                ),
              ),
              if (searching)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: c.uiText('Cari file', 'Search files'),
                    ),
                    onChanged: (s) => setState(() => query = s),
                  ),
                ),
              if (loading)
                const Expanded(
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (workspace && failed)
                Expanded(
                  child: Center(
                    child: TextButton(
                      onPressed: _workspace,
                      child: Text(c.uiText('Coba lagi', 'Retry')),
                    ),
                  ),
                )
              else ...[
                Expanded(
                  child: ListView(
                    controller: scroll,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    children: [
                      header,
                      if (workspace)
                        DiffNote(
                          c.uiText(
                            'Termasuk edit di luar giliran ini.',
                            'Includes edits made outside this turn.',
                          ),
                        ),
                      if (!workspace && turn.data['partial'] == true)
                        DiffNote(
                          c.uiText(
                            'Hanya sebagian file dapat ditinjau. Buka Ruang kerja untuk daftar Git.',
                            'Some files are unavailable. See Workspace for the Git list.',
                          ),
                        ),
                      if (list.isNotEmpty)
                        card
                      else
                        DiffNote(
                          c.uiText(
                            'Tidak ada file yang cocok.',
                            'No matching files.',
                          ),
                        ),
                      if (!workspace) ...[
                        DiffNote(
                          c.uiText(
                            'Perubahan langsung diterapkan. Status tinjauan hanya mencatat progres.',
                            'Changes are applied automatically. Reviewing only tracks your progress.',
                          ),
                        ),
                        if (pending.any((e) => e['can_restore'] == true))
                          TextButton.icon(
                            onPressed: () => _restore(),
                            icon: const Icon(Icons.restore),
                            label: Text(
                              c.uiText('Opsi pemulihan', 'Restore options'),
                            ),
                          ),
                        if (pending.any((e) => e['can_restore'] != true))
                          DiffNote(
                            c.uiText(
                              'File tanpa checkpoint terverifikasi hanya bisa ditinjau.',
                              'Files without a verified checkpoint are read-only.',
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: next.isEmpty
                          ? () => Navigator.pop(context)
                          : () {
                              final idx = next.indexWhere(
                                (f) => f['path'] == opened,
                              );
                              final f = next[(idx + 1) % next.length];
                              setState(() => opened = text(f, 'path'));
                              WidgetsBinding.instance.addPostFrameCallback((_) {
                                if (!mounted || !scroll.hasClients) return;
                                final target = _keyFor(
                                  text(f, 'path'),
                                ).currentContext;
                                if (target != null) {
                                  Scrollable.ensureVisible(
                                    target,
                                    alignment: 0,
                                    duration: const Duration(milliseconds: 200),
                                  );
                                }
                              });
                            },
                      child: Text(
                        next.isEmpty
                            ? c.uiText('Kembali ke chat', 'Back to chat')
                            : c.uiText(
                                'File berikutnya',
                                'Next unreviewed file',
                              ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
  final keys = <String, GlobalKey>{};
  GlobalKey _keyFor(String path) => keys.putIfAbsent(path, () => GlobalKey());
}
