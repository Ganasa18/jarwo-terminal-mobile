import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/github/github_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/github/pull_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/github/pull_state.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/core/components/list/view_switch.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/domain/models/github/github.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/github/widgets/file_rows.dart';
import 'package:jarwo_terminal_mobile/presentation/github/widgets/github_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/github/widgets/pull_sheets.dart';
import 'package:jarwo_terminal_mobile/presentation/github/widgets/thread_rows.dart';
import 'package:jarwo_terminal_mobile/presentation/github/widgets/write_bar.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/main_header.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// One pull request: what was said about it, its commits, its files.
@RoutePage()
class PullScreen extends StatefulWidget {
  const PullScreen({super.key, required this.number});
  final int number;

  @override
  State<PullScreen> createState() => _PullScreenState();
}

class _PullScreenState extends State<PullScreen> {
  late final _pull = PullCubit(
    context.read<TerminalCubit>(),
    context.read<GithubCubit>(),
    widget.number,
  );
  int _view = 0;

  @override
  void dispose() {
    unawaited(_pull.close());
    super.dispose();
  }

  void _show(int view) {
    setState(() => _view = view);
    if (view == 2 && _pull.state.files == null) unawaited(_pull.loadFiles());
  }

  void _openFile(int at) => unawaited(
    context.router.push<void>(
      PatchRoute(files: _pull.state.files!, at: at, pull: _pull),
    ),
  );

  /// From a comment to its line.
  Future<void> _openThread(GithubThread t) async {
    if (_pull.state.files == null) await _pull.loadFiles();
    if (!mounted) return;
    final at = _pull.state.files?.indexWhere((f) => f.path == t.path) ?? -1;
    if (at >= 0) return _openFile(at);
    final error = _pull.state.filesError;
    if (error != null) return showFailure(context, error);
    tell(
      context,
      context.uiText(
        'File ini tidak ada lagi di PR.',
        'This file is no longer in the PR.',
      ),
    );
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<PullCubit, PullState>(
    bloc: _pull,
    builder: (context, state) {
      final p = state.pull;
      final project = workspaceName(
        context,
        context.watch<TerminalCubit>().state,
        _pull.root,
      );
      return Scaffold(
        // [WriteBar] makes its own room over the keyboard.
        appBar: AppBar(
          titleSpacing: 0,
          title: TwoLineTitle('Pull request #${widget.number}', project),
          bottom: p == null
              ? null
              : ViewSwitch(
                  views: [
                    (context.uiText('Komentar', 'Comments'), p.talk),
                    (context.uiText('Commit', 'Commits'), p.commitsTotal),
                    (context.uiText('File', 'Files'), p.files),
                  ],
                  at: _view,
                  onPick: _show,
                ),
          actions: [
            if (p != null)
              LinkMenu(
                url: p.url,
                more: [
                  // The other one is the button at the bottom.
                  if (p.row.open && p.row.mine && p.canMerge)
                    (
                      context.uiText('Kirim review', 'Send a review'),
                      () => unawaited(showReview(context, _pull)),
                    ),
                  if (p.canMerge && !p.row.mine)
                    (
                      context.uiText('Gabungkan', 'Merge'),
                      () => unawaited(showMerge(context, _pull)),
                    ),
                ],
              ),
          ],
        ),
        bottomNavigationBar: p == null
            ? null
            : WriteBar(onSend: _pull.comment, action: _action(context, p)),
        body: p == null
            ? Center(
                child: state.error == null
                    ? const CircularProgressIndicator()
                    : EmptyMessage(
                        uiErrorText(context, state.error!),
                        icon: Icons.error_outline,
                      ),
              )
            : RefreshIndicator(
                onRefresh: () async {
                  await _pull.load();
                  if (_view == 2) await _pull.loadFiles();
                },
                child: ListView(
                  key: ValueKey(_view),
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: switch (_view) {
                    0 => _talk(context, p),
                    1 => _commits(context, p),
                    _ => _files(context, state, p),
                  },
                ),
              ),
      );
    },
  );

  Widget? _action(BuildContext context, PullRequest p) {
    if (!p.row.open) return null;
    final merge = p.row.mine && p.canMerge;
    return FilledButton(
      style: barButton,
      onPressed: () => unawaited(
        merge ? showMerge(context, _pull) : showReview(context, _pull),
      ),
      child: Text(merge ? context.uiText('Gabungkan', 'Merge') : 'Review'),
    );
  }

  List<Widget> _talk(BuildContext context, PullRequest p) {
    final l = context.interfaceLanguage;
    final (icon, color, stands) = pullLook(context, p.row);
    final checks = checksText(l, p.checks);
    final said = [
      for (final c in p.comments) (c.at, SaidRow.of(c)),
      for (final r in p.reviews) (r.at, _review(context, r)),
      for (final t in p.threads)
        (
          t.at,
          ThreadRows(
            key: ValueKey(t.id),
            thread: t,
            pull: _pull,
            onOpen: () => unawaited(_openThread(t)),
          ),
        ),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 4, 14),
        child: Text(p.row.title, style: pageTitle),
      ),
      BoxCard(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
              if (checks != null && p.row.open)
                FactRow(
                  switch (p.checks.sum) {
                    'fail' => Icons.highlight_off,
                    'wait' => Icons.autorenew,
                    _ => Icons.check_circle_outline,
                  },
                  AppColors.ink(context, switch (p.checks.sum) {
                    'fail' => AppColors.qa,
                    'wait' => AppColors.busy,
                    _ => AppColors.done,
                  }),
                  checks,
                ),
              // The line above already says how the tests went.
              if (checks == null ||
                  p.row.ready ||
                  p.row.needsReview ||
                  !p.row.open ||
                  p.row.draft ||
                  p.row.review == 'changes' ||
                  (p.row.conflicts ?? false))
                FactRow(icon, color, stands),
              FactRow(
                Icons.call_split,
                Theme.of(context).colorScheme.onSurfaceVariant,
                l.text(
                  'Masuk ke ${p.base} dari ${p.head}',
                  'Into ${p.base} from ${p.head}',
                ),
              ),
            ],
          ),
        ),
      ),
      SaidRow(
        author: p.body.author,
        mine: p.body.mine,
        at: p.body.at,
        text: p.body.body.isEmpty
            ? l.text('_Tanpa penjelasan._', '_No description._')
            : p.body.body,
      ),
      for (final (_, row) in said) ...[const Divider(height: 1), row],
    ];
  }

  Widget _review(BuildContext context, GithubComment r) => SaidRow(
    author: r.author,
    mine: r.mine,
    at: r.at,
    text: r.body,
    note: switch (r.verdict) {
      'approved' => context.uiText('menyetujui', 'approved'),
      'changes' => context.uiText('minta perubahan', 'asked for changes'),
      _ => '',
    },
    noteColor: AppColors.ink(
      context,
      r.verdict == 'approved' ? AppColors.done : AppColors.ask,
    ),
  );

  List<Widget> _commits(BuildContext context, PullRequest p) {
    final rows = <Widget>[];
    var day = '';
    for (final c in p.commits.reversed) {
      final of = dayText(context, c.at);
      if (of != day) {
        rows.add(SectionTitle(of, top: day.isEmpty ? 6 : 24));
        day = of;
      }
      rows.add(
        LeafRow(
          icon: Icons.commit,
          title: c.title,
          detail: [
            TextSpan(
              text: '${c.author} · ${clockText(context, c.at)} · ${c.short} · ',
            ),
            ...countSpans(context, c.add, c.del),
          ],
          onTap: () => unawaited(
            context.router.push<void>(CommitRoute(pull: _pull, commit: c)),
          ),
        ),
      );
    }
    if (p.commits.length < p.commitsTotal) {
      rows.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
          child: Text(
            context.uiText(
              '${p.commits.length} commit terbaru dari ${p.commitsTotal}',
              'The newest ${p.commits.length} of ${p.commitsTotal} commits',
            ),
            style: rowDetail(context),
          ),
        ),
      );
    }
    return rows;
  }

  List<Widget> _files(BuildContext context, PullState state, PullRequest p) {
    final files = state.files;
    if (files == null) {
      return [
        const SizedBox(height: 64),
        if (state.filesError == null)
          const Center(child: CircularProgressIndicator())
        else
          EmptyMessage(
            uiErrorText(context, state.filesError!),
            icon: Icons.error_outline,
          ),
      ];
    }
    final comments = <String, int>{};
    void count(String path, int n) =>
        comments[path] = (comments[path] ?? 0) + n;
    for (final t in p.threads) {
      count(t.path, t.comments.length);
    }
    for (final d in state.drafts) {
      count(d.path, 1);
    }
    return [
      FileRows(files: files, comments: comments, onOpen: _openFile),
      if (files.length < p.files)
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
          child: Text(
            context.uiText(
              '${files.length} file pertama dari ${p.files}',
              'The first ${files.length} of ${p.files} files',
            ),
            style: rowDetail(context),
          ),
        ),
    ];
  }
}
