import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/diff_widgets.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/turn_reviews.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

enum _Stage { options, one, select, confirm, conflict, compare, complete }

@RoutePage()
class TurnRestoreScreen extends StatefulWidget {
  const TurnRestoreScreen({super.key, required this.turn, this.initial});
  final ReviewTurn turn;
  final Json? initial;
  @override
  State<TurnRestoreScreen> createState() => _TurnRestoreScreenState();
}

class _TurnRestoreScreenState extends State<TurnRestoreScreen> {
  ReviewTurn get turn => widget.turn;
  final selected = <int>{};
  List<Json> files = [];
  List<int> conflicts = [];
  var stage = _Stage.options;
  var previous = _Stage.options;
  bool working = false, all = false;
  String? error;
  Json? comparison;
  int comparing = 0;
  int id(Json f) => number(f, 'index');
  List<Json> get chosen =>
      files.where((f) => selected.contains(id(f))).toList();
  String tr(String id, String en) => context.uiText(id, en);
  @override
  void initState() {
    super.initState();
    files = turn.files.where((f) => f['restored'] != true).toList();
    if (widget.initial != null) {
      stage = _Stage.confirm;
      selected.add(id(widget.initial!));
    }
  }

  void go(_Stage s) => setState(() {
    stage = s;
    error = null;
  });
  void preview(Iterable<int> ids, {bool everything = false}) {
    final batch = ids.toSet();
    if (batch.isEmpty) return;
    previous = stage;
    selected
      ..clear()
      ..addAll(batch);
    all = everything;
    go(_Stage.confirm);
  }

  Future<void> restore() async {
    if (working || stage != _Stage.confirm || selected.isEmpty) return;
    setState(() {
      working = true;
      error = null;
    });
    try {
      final reply = await turn.call('turn_restore', {
        'indices': selected.toList(),
        'confirm': true,
      });
      if (!mounted) return;
      if (reply['conflicts'] is List) {
        conflicts = (reply['conflicts'] as List).whereType<int>().toList();
        go(_Stage.conflict);
      } else if (reply['review'] is Json) {
        turn.update(reply['review'] as Json);
        go(_Stage.complete);
      } else {
        throw StateError('missing confirmation');
      }
    } catch (e) {
      if (!mounted) return;
      error = e.toString().contains('busy')
          ? tr('Tunggu hingga agen selesai.', 'Wait until the agent finishes.')
          : tr(
              'Pemulihan belum terkonfirmasi. Periksa file di PC sebelum mencoba lagi.',
              'Restore not confirmed. Check the files on your PC before retrying.',
            );
      try {
        final r = await turn.call('turn_review');
        if (mounted && r['review'] is Json) {
          turn.update(r['review'] as Json);
          if (turn.files
              .where((f) => selected.contains(id(f)))
              .every((f) => f['restored'] == true)) {
            go(_Stage.complete);
          }
        }
      } catch (_) {}
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  Future<void> compare(int index) async {
    setState(() {
      working = true;
      error = null;
    });
    try {
      comparison = await turn.call('turn_compare', {'index': index});
      comparing = index;
      if (mounted) go(_Stage.compare);
    } catch (_) {
      if (mounted) {
        error = tr(
          'Perbandingan tidak tersedia. File tetap aman.',
          'Comparison unavailable. No files were changed.',
        );
      }
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  Widget file(
    Json f, {
    bool check = false,
    bool single = false,
    bool restored = false,
    bool conflict = false,
  }) {
    final index = id(f);
    final path = text(f, 'path');
    final can = f['can_restore'] == true;
    void toggle() {
      setState(() {
        if (!selected.add(index)) selected.remove(index);
      });
    }

    return ListTile(
      enabled: !working && (!check && !single || can),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
      leading: check
          ? Checkbox(
              value: selected.contains(index),
              onChanged: can ? (_) => toggle() : null,
            )
          : Icon(
              restored ? Icons.restore : Icons.insert_drive_file_outlined,
              size: 19,
            ),
      title: Text(
        path.split('/').last,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
      subtitle: Text(
        !can
            ? tr('Tanpa checkpoint', 'No checkpoint')
            : path.contains('/')
            ? path.substring(0, path.lastIndexOf('/'))
            : tr('Akar proyek', 'Project root'),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: restored
          ? Text(
              tr('Dipulihkan', 'Restored'),
              style: const TextStyle(color: AppColors.done),
            )
          : conflict
          ? const Icon(Icons.chevron_right)
          : DiffCounts(number(f, 'add'), number(f, 'del')),
      onTap: conflict
          ? () => compare(index)
          : check
          ? toggle
          : single
          ? () => preview([index])
          : null,
    );
  }

  Widget group(Iterable<Widget> children) =>
      Card(child: Column(children: children.toList()));
  Widget title(String s) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Text(s, style: Theme.of(context).textTheme.headlineSmall),
  );
  Widget note(String s) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Text(s),
  );
  Widget option(IconData icon, String s, VoidCallback? tap) => ListTile(
    leading: Icon(icon),
    title: Text(s),
    trailing: const Icon(Icons.chevron_right),
    onTap: tap,
    enabled: tap != null,
  );
  List<Widget> diff(String key) => [
    for (final h in parseHunks(text(comparison!, key))) ...[
      DiffNote(h.header),
      for (final l in h.lines) DiffLineRow(l),
    ],
  ];
  void changeSelection() {
    selected.removeAll(conflicts);
    go(_Stage.select);
  }

  void back() {
    if (working) return;
    if (stage == _Stage.complete) {
      context.router.pop(true);
      return;
    }
    if (stage == _Stage.options ||
        stage == _Stage.conflict ||
        widget.initial != null &&
            stage == _Stage.confirm &&
            previous == _Stage.options) {
      context.router.pop();
      return;
    }
    go(switch (stage) {
      _Stage.confirm => previous,
      _Stage.compare => _Stage.conflict,
      _ => _Stage.options,
    });
  }

  @override
  Widget build(BuildContext context) {
    final valid = files.where((f) => f['can_restore'] == true).map(id).toList();
    final count = chosen.length;
    final n = valid.length;
    final time = TimeOfDay.fromDateTime(
      DateTime.fromMillisecondsSinceEpoch(number(turn.data, 'at')),
    ).format(context);
    final checkpoint = Card(
      child: ListTile(
        leading: const Icon(Icons.history),
        title: Text(tr('Sebelum giliran ini', 'Before this turn')),
        subtitle: Text(
          [
            time,
            tr('Checkpoint lokal di PC', 'Local checkpoint on PC'),
          ].join(' · '),
        ),
      ),
    );
    String heading = tr('Perubahan', 'Changes'),
        action = '',
        cancel = tr('Batal', 'Cancel');
    VoidCallback? submit;
    final body = <Widget>[];
    switch (stage) {
      case _Stage.options:
        body.addAll([
          title(tr('Giliran ini', 'This turn')),
          group(files.map((f) => file(f, single: true))),
          note(
            tr(
              'Perubahan tetap diterapkan kecuali kamu memilih untuk memulihkannya.',
              'Changes stay applied unless you restore them.',
            ),
          ),
          title(tr('Opsi pemulihan', 'Restore options')),
          group([
            option(
              Icons.insert_drive_file_outlined,
              tr('Pulihkan file', 'Restore file'),
              () => go(_Stage.one),
            ),
            option(
              Icons.checklist,
              tr('Pulihkan pilihan', 'Restore selected'),
              () {
                selected.clear();
                go(_Stage.select);
              },
            ),
            option(
              Icons.restore,
              tr('Pulihkan semua', 'Restore all'),
              n == files.length && turn.data['partial'] != true
                  ? () => preview(valid, everything: true)
                  : null,
            ),
          ]),
          if (n != files.length || turn.data['partial'] == true)
            note(
              tr(
                'Pemulihan semua memerlukan checkpoint untuk setiap file.',
                'Restore all requires a checkpoint for every file.',
              ),
            ),
        ]);
      case _Stage.one:
        heading = tr('Pilih satu file', 'Choose one file');
        body.add(group(files.map((f) => file(f, single: true))));
      case _Stage.select:
        heading = tr('Pilih file', 'Select files');
        body.addAll([
          title(tr('$count dari $n dipilih', '$count of $n selected')),
          TextButton(
            onPressed: () => setState(() {
              selected.clear();
              if (count < n) selected.addAll(valid);
            }),
            child: Text(
              count == n
                  ? tr('Hapus pilihan', 'Clear selection')
                  : tr('Pilih semua', 'Select all'),
            ),
          ),
          group(files.map((f) => file(f, check: true))),
          checkpoint,
        ]);
        action = tr('Tinjau pilihan', 'Review selection');
        if (count > 0) submit = () => preview(selected);
      case _Stage.confirm:
        heading = tr('Pratinjau pemulihan', 'Restore preview');
        final name = text(chosen.first, 'path').split('/').last;
        body.addAll([
          title(
            all
                ? tr('Pulihkan semua $count file?', 'Restore all $count files?')
                : count == 1
                ? tr('Pulihkan $name?', 'Restore $name?')
                : tr('Pulihkan $count file?', 'Restore $count files?'),
          ),
          note(
            tr(
              'Batalkan edit giliran ini pada file di bawah. File lain tetap seperti sekarang.',
              'Undo this turn’s edits to the files below. Other files stay as they are.',
            ),
          ),
          checkpoint,
          Row(
            children: [
              Expanded(
                child: note(tr('Edit yang akan dibatalkan', 'Edits to undo')),
              ),
              DiffCounts(
                chosen.fold<int>(0, (v, f) => v + number(f, 'add')),
                chosen.fold<int>(0, (v, f) => v + number(f, 'del')),
              ),
            ],
          ),
          group(chosen.map((f) => file(f))),
          note(
            tr(
              'Pemulihan dijeda jika ada edit lebih baru.',
              'If any file has newer edits, the restore will pause for review.',
            ),
          ),
        ]);
        action = all
            ? tr('Pulihkan semua', 'Restore all')
            : count == 1
            ? tr('Pulihkan file', 'Restore file')
            : tr('Pulihkan pilihan', 'Restore selected');
        submit = restore;
      case _Stage.conflict:
        heading = tr('Pemulihan dijeda', 'Restore paused');
        body.addAll([
          title(tr('Ada perubahan baru', 'Newer edits found')),
          note(
            tr(
              'Belum ada file yang dipulihkan. Ketuk file untuk membandingkan.',
              'Nothing was restored. Tap a file to compare edits.',
            ),
          ),
          group(
            files
                .where((f) => conflicts.contains(id(f)))
                .map((f) => file(f, conflict: true)),
          ),
          option(
            Icons.checklist,
            tr('Ubah pilihan', 'Change selection'),
            changeSelection,
          ),
        ]);
        action = tr('Bandingkan edit', 'Compare edits');
        cancel = tr('Pertahankan file sekarang', 'Keep current files');
        submit = () => compare(conflicts.first);
      case _Stage.compare:
        heading = tr('Bandingkan edit', 'Compare edits');
        body.addAll([
          title(text(files.firstWhere((f) => id(f) == comparing), 'path')),
          note(tr('Sebelum dan sesudah giliran', 'Before and after this turn')),
          ...diff('patch'),
          note(
            tr(
              'Akhir giliran dan file sekarang',
              'End of turn vs. current file',
            ),
          ),
          ...diff('newer'),
          note(
            tr(
              'Keluarkan file ini dari pilihan agar edit terbaru tetap aman.',
              'Exclude this file to preserve newer edits.',
            ),
          ),
        ]);
        action = tr('Ubah pilihan', 'Change selection');
        submit = changeSelection;
      case _Stage.complete:
        final others = files.where((f) => !selected.contains(id(f)));
        body.addAll([
          title(
            tr(
              '$count file dipulihkan',
              count == 1 ? '1 file restored' : '$count files restored',
            ),
          ),
          group(chosen.map((f) => file(f, restored: true))),
          if (others.isNotEmpty) ...[
            note(tr('Masih diterapkan', 'Still applied')),
            group(others.map((f) => file(f))),
          ],
          note(
            tr(
              'Perubahan lain di ruang kerja tetap utuh.',
              'Other workspace changes were left untouched.',
            ),
          ),
        ]);
        action = tr('Kembali ke chat', 'Back to chat');
        submit = back;
    }
    return PopScope<bool>(
      canPop: !working && (stage == _Stage.options || stage == _Stage.conflict),
      onPopInvokedWithResult: (popped, _) {
        if (!popped) back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: back),
          title: Text(heading),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  key: ValueKey(stage),
                  padding: const EdgeInsets.all(16),
                  children: body,
                ),
              ),
              if (error != null) DiffNote(error!),
              if (working) const LinearProgressIndicator(),
              if (action.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: stage == _Stage.confirm
                          ? FilledButton.styleFrom(
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.error,
                            )
                          : null,
                      onPressed: working ? null : submit,
                      child: Text(action),
                    ),
                  ),
                ),
              if (stage != _Stage.complete)
                TextButton(
                  onPressed: working ? null : back,
                  child: Text(cancel),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
