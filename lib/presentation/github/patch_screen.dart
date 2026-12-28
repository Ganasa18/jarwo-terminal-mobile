import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/bloc/github/pull_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/github/pull_state.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/domain/models/github/github.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/github/widgets/github_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/github/widgets/pull_sheets.dart';
import 'package:jarwo_terminal_mobile/presentation/github/widgets/thread_rows.dart';
import 'package:jarwo_terminal_mobile/presentation/github/widgets/write_bar.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/diff_widgets.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// The changes in one file, one file after the other. With a [pull], a
/// pressed line takes a comment that goes with the review.
@RoutePage()
class PatchScreen extends StatefulWidget {
  const PatchScreen({
    super.key,
    required this.files,
    required this.at,
    this.pull,
  });
  final List<PatchFile> files;
  final int at;
  final PullCubit? pull;

  @override
  State<PatchScreen> createState() => _PatchScreenState();
}

/// A line of the page: a gap between hunks, or a line of code.
typedef _Row = ({String gap, HunkLine? line});

class _PatchScreenState extends State<PatchScreen> {
  late int _at = widget.at;
  late List<_Row> _rows = _read();

  PatchFile get _file => widget.files[_at];

  List<_Row> _read() => [
    for (final (i, h) in parseHunks(_file.patch).indexed) ...[
      if (i > 0) (gap: '⋯', line: null),
      for (final line in h.lines) (gap: '', line: line),
    ],
  ];

  void _go(int at) => setState(() {
    _at = at;
    _rows = _read();
  });

  /// A removed line is known by its old number, any other by its new one.
  static (bool, int) _place(HunkLine l) =>
      l.mark == '-' ? (true, l.oldNo) : (false, l.newNo);

  Future<void> _write(HunkLine line, [LineDraft? draft]) async {
    final (old, no) = _place(line);
    final text = await askText(
      context,
      title: context.uiText('Komentar di baris $no', 'Comment on line $no'),
      button: context.uiText('Simpan ke review', 'Add to the review'),
      initial: draft?.text ?? '',
      about: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: DiffLineRow(line),
      ),
    );
    if (text == null) return;
    widget.pull!.draft(
      LineDraft(path: _file.path, line: no, old: old, text: text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pull = widget.pull;
    return pull == null
        ? _page(context, null)
        : StreamBuilder<PullState>(
            stream: pull.stream,
            initialData: pull.state,
            builder: (context, state) => _page(context, state.data),
          );
  }

  Widget _page(BuildContext context, PullState? state) {
    final l = context.interfaceLanguage;
    final f = _file;
    final reviewing = state != null && (state.pull?.row.open ?? false);
    final header = <Widget>[
      if (f.was.isNotEmpty)
        DiffNote(l.text('Dulu bernama ${f.was}', 'It was named ${f.was}')),
      if (_rows.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 64),
          child: EmptyMessage(
            f.large
                ? l.text(
                    'File ini terlalu besar untuk ditampilkan di HP.',
                    'This file is too large to show on the phone.',
                  )
                : l.text(
                    'Tidak ada baris yang bisa ditampilkan, misalnya gambar.',
                    'There are no lines to show, as with a picture.',
                  ),
            icon: Icons.description_outlined,
          ),
        )
      else if (reviewing)
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
          child: Text(
            l.text(
              'Ketuk sebuah baris untuk mengomentarinya.',
              'Tap a line to comment on it.',
            ),
            style: rowDetail(context),
          ),
        ),
    ];
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TwoLineTitle(
          f.name,
          [
            if (f.folder.isNotEmpty) f.folder,
            '+${f.add} −${f.del}',
          ].join(' · '),
        ),
      ),
      bottomNavigationBar: widget.files.length < 2 && !reviewing
          ? null
          : _bar(context, state, reviewing: reviewing),
      body: ListView.builder(
        // A new file starts at its top.
        key: ValueKey(_at),
        padding: const EdgeInsets.only(top: 4, bottom: 24),
        itemCount: header.length + _rows.length,
        itemBuilder: (context, i) => i < header.length
            ? header[i]
            : _line(
                context,
                _rows[i - header.length],
                state,
                reviewing: reviewing,
              ),
      ),
    );
  }

  Widget _line(
    BuildContext context,
    _Row row,
    PullState? state, {
    required bool reviewing,
  }) {
    final line = row.line;
    if (line == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Text(
          row.gap,
          textAlign: TextAlign.center,
          style: rowDetail(context),
        ),
      );
    }
    final (old, no) = _place(line);
    final path = _file.path;
    final drafts = state?.drafts.where(
      (d) => d.path == path && d.old == old && d.line == no,
    );
    final threads = state?.pull?.threads.where(
      (t) => t.path == path && t.old == old && t.line == no && no > 0,
    );
    final said = [
      for (final t in threads ?? const <GithubThread>[])
        ThreadRows(key: ValueKey(t.id), thread: t, pull: widget.pull!),
      for (final d in drafts ?? const <LineDraft>[]) _draft(context, line, d),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: reviewing && no > 0
              ? () => unawaited(_write(line, drafts?.firstOrNull))
              : null,
          child: DiffLineRow(line),
        ),
        if (said.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: BoxCard(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  children: [
                    for (final (i, w) in said.indexed) ...[
                      if (i > 0) const Divider(height: 1),
                      w,
                    ],
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _draft(BuildContext context, HunkLine line, LineDraft d) {
    final style = TextButton.styleFrom(
      foregroundColor: Theme.of(context).colorScheme.onSurface,
      padding: const EdgeInsets.symmetric(horizontal: 8),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.uiText(
              'Belum dikirim, ikut review kamu',
              'Not sent yet, goes with your review',
            ),
            style: rowDetail(context).copyWith(
              color: AppColors.ink(context, AppColors.ask),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(d.text, style: bodyText),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                style: style,
                onPressed: () => unawaited(_write(line, d)),
                child: Text(context.uiText('Ubah', 'Edit')),
              ),
              TextButton(
                style: style,
                onPressed: () => widget.pull!.draft(
                  LineDraft(path: d.path, line: d.line, old: d.old, text: ''),
                ),
                child: Text(context.uiText('Hapus', 'Delete')),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _bar(
    BuildContext context,
    PullState? state, {
    required bool reviewing,
  }) {
    final l = context.interfaceLanguage;
    final last = widget.files.length - 1;
    final drafts = state?.drafts.length ?? 0;
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(8, 10, 16, 10),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              IconButton(
                tooltip: l.text('File sebelumnya', 'Previous file'),
                onPressed: _at > 0 ? () => _go(_at - 1) : null,
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  l.text(
                    '${_at + 1} dari ${last + 1}',
                    '${_at + 1} of ${last + 1}',
                  ),
                  textAlign: TextAlign.center,
                  style: rowDetail(context).copyWith(fontSize: 14.5),
                ),
              ),
              IconButton(
                tooltip: l.text('File berikutnya', 'Next file'),
                onPressed: _at < last ? () => _go(_at + 1) : null,
                icon: const Icon(Icons.chevron_right),
              ),
              if (reviewing) ...[
                const SizedBox(width: 8),
                FilledButton(
                  style: barButton,
                  onPressed: () => unawaited(showReview(context, widget.pull!)),
                  child: Text(drafts == 0 ? 'Review' : 'Review ($drafts)'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
