import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/github/github_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/github/github_state.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/core/components/list/view_switch.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/domain/models/github/github.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/github/widgets/github_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/main_header.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/workspace_sheet.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// The pull requests and issues of the chosen project, what needs the owner
/// first.
@RoutePage()
class GithubScreen extends StatefulWidget {
  const GithubScreen({super.key});

  @override
  State<GithubScreen> createState() => _GithubScreenState();
}

class _GithubScreenState extends State<GithubScreen> {
  bool _issues = false;

  /// The folded lists that were opened.
  final _unfolded = <GithubList>{};

  /// The search field is in the bar; its words once they were sent.
  bool _searching = false;
  final _words = TextEditingController();
  Future<List<GithubRow>>? _found;
  bool _visible = false;

  GithubList get _open => _issues ? GithubList.issues : GithubList.pulls;
  GithubList get _past => _issues ? GithubList.closed : GithubList.merged;

  @override
  void dispose() {
    _words.dispose();
    super.dispose();
  }

  void _refreshOld() => context.read<GithubCubit>().refreshOld([
    _open,
    if (_unfolded.contains(_past)) _past,
  ]);

  void _show(int view) {
    setState(() => _issues = view == 1);
    _refreshOld();
    if (_found != null) _search();
  }

  void _search() {
    final words = _words.text.trim();
    final found = words.isEmpty
        ? null
        : context.read<GithubCubit>().search(words, issues: _issues);
    setState(() {
      _found = found;
    });
  }

  void _endSearch() {
    _words.clear();
    setState(() {
      _searching = false;
      _found = null;
    });
  }

  void _openRow(GithubRow r) => unawaited(
    context.router.push<void>(
      _issues ? IssueRoute(number: r.number) : PullRoute(number: r.number),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final terminal = context.watch<TerminalCubit>().state;
    final state = context.watch<GithubCubit>().state;
    // Coming to this tab reads what is older than a minute.
    final visible = TickerMode.of(context);
    if (visible && !_visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _refreshOld();
      });
    }
    _visible = visible;
    final views = ViewSwitch(
      views: [
        (
          context.uiText('Pull request', 'Pull requests'),
          _count(state, GithubList.pulls),
        ),
        (context.uiText('Issue', 'Issues'), _count(state, GithubList.issues)),
      ],
      at: _issues ? 1 : 0,
      onPick: _show,
    );
    final usable = state.supported && state.online;
    return Scaffold(
      appBar: _searching
          ? AppBar(
              titleSpacing: 0,
              leading: IconButton(
                tooltip: context.uiText('Tutup pencarian', 'Close search'),
                icon: const Icon(Icons.arrow_back),
                onPressed: _endSearch,
              ),
              title: TextField(
                controller: _words,
                autofocus: true,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _search(),
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: context.uiText(
                    'Cari judul atau isi',
                    'Search titles and texts',
                  ),
                ),
              ),
              actions: [
                IconButton(
                  tooltip: context.uiText('Cari', 'Search'),
                  icon: const Icon(Icons.search),
                  onPressed: _search,
                ),
              ],
              bottom: views,
            )
          : shellAppBar(
              context,
              title: 'GitHub',
              subtitle: state.root.isEmpty
                  ? connectionText(context, terminal)
                  : '${workspaceName(context, terminal, state.root)} / '
                        '${connectionText(context, terminal)}',
              onTitle: terminal.workspaces.length < 2
                  ? null
                  : () => unawaited(pickWorkspace(context)),
              titleTooltip: context.uiText('Pilih proyek', 'Choose a project'),
              bottom: views,
              actions: [
                if (usable)
                  IconButton(
                    tooltip: context.uiText('Cari', 'Search'),
                    icon: const Icon(Icons.search),
                    onPressed: () => setState(() => _searching = true),
                  ),
                if (usable && _issues)
                  IconButton(
                    tooltip: context.uiText('Buat issue', 'New issue'),
                    icon: const Icon(Icons.add),
                    onPressed: () => unawaited(
                      context.router.push<void>(const NewIssueRoute()),
                    ),
                  ),
              ],
            ),
      body: RefreshIndicator(
        onRefresh: () async {
          if (_found != null) return _search();
          final github = context.read<GithubCubit>();
          await Future.wait([
            github.load(_open),
            if (_unfolded.contains(_past)) github.load(_past),
          ]);
        },
        child: _found != null
            ? _results(context)
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                children: _lists(context, state, terminal),
              ),
      ),
    );
  }

  static int? _count(GithubState s, GithubList list) {
    if (s.rows.isEmpty) return null;
    return list == GithubList.pulls ? s.counts.pulls : s.counts.issues;
  }

  List<Widget> _lists(
    BuildContext context,
    GithubState state,
    TerminalState terminal,
  ) {
    final l = context.interfaceLanguage;
    final rows = state.rows[_open];
    if (rows == null) {
      final Widget child;
      if (!terminal.connected) {
        child = EmptyMessage(
          l.text(
            'PR dan issue muncul setelah PC tersambung.',
            'PRs and issues appear once your PC is connected.',
          ),
          icon: Icons.merge,
        );
      } else if (!state.supported) {
        child = EmptyMessage(
          l.text(
            'Perbarui Jarwo Terminal di PC untuk melihat PR dan issue di sini.',
            'Update Jarwo Terminal on the PC to see PRs and issues here.',
          ),
          icon: Icons.update,
        );
      } else if (state.error != null && !state.loading.contains(_open)) {
        child = EmptyMessage(
          uiErrorText(context, state.error!),
          icon: Icons.error_outline,
        );
      } else {
        child = const Center(child: CircularProgressIndicator());
      }
      return [const SizedBox(height: 64), child];
    }
    bool needs(GithubRow r) => _issues ? r.forYou : r.needsYou;
    final yours = rows.where(needs).toList();
    final others = rows.where((r) => !needs(r)).toList();
    final past = _issues ? state.counts.closed : state.counts.merged;
    return [
      if (rows.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 40, bottom: 24),
          child: EmptyMessage(
            _issues
                ? l.text('Tidak ada issue terbuka', 'No open issues')
                : l.text('Tidak ada PR terbuka', 'No open pull requests'),
            icon: Icons.check_circle_outline,
          ),
        ),
      if (yours.isNotEmpty) ...[
        SectionTitle(
          _issues
              ? l.text('Untuk kamu', 'For you')
              : l.text('Butuh kamu', 'Needs you'),
          count: yours.length,
          top: 6,
        ),
        for (final r in yours) _row(context, r),
      ],
      if (others.isNotEmpty) ...[
        SectionTitle(
          _issues
              ? l.text('Lainnya', 'Others')
              : l.text('Masih berjalan', 'Still going'),
          count: others.length,
          top: yours.isEmpty ? 6 : 24,
        ),
        for (final r in others) _row(context, r),
      ],
      if (past > 0) ..._pastRows(context, state, past),
    ];
  }

  List<Widget> _pastRows(BuildContext context, GithubState state, int count) {
    final list = _past;
    final open = _unfolded.contains(list);
    final rows = state.rows[list];
    return [
      const Divider(height: 20),
      PlainRow(
        leading: Icon(
          Icons.check_circle_outline,
          size: 22,
          color: AppColors.ink(context, AppColors.done),
        ),
        title: _issues
            ? context.uiText('Sudah ditutup', 'Closed')
            : context.uiText('Sudah digabung', 'Merged'),
        trailing: Row(
          children: [
            Text('$count', style: rowDetail(context)),
            const SizedBox(width: 6),
            Icon(
              open ? Icons.expand_less : Icons.expand_more,
              size: 22,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ],
        ),
        onTap: () {
          setState(() => open ? _unfolded.remove(list) : _unfolded.add(list));
          _refreshOld();
        },
      ),
      if (open && rows == null)
        const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
      if (open && rows != null) ...[
        for (final r in rows) _row(context, r),
        if (rows.length < count)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
            child: Text(
              context.uiText(
                '${rows.length} yang terbaru. Pakai pencarian untuk yang lebih lama.',
                'The newest ${rows.length}. Use search for older ones.',
              ),
              style: rowDetail(context),
            ),
          ),
      ],
    ];
  }

  Widget _row(BuildContext context, GithubRow r) {
    final l = context.interfaceLanguage;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final (icon, color, state) = !_issues
        ? pullLook(context, r)
        : r.open
        ? (
            Icons.radio_button_checked,
            AppColors.ink(context, AppColors.done),
            '',
          )
        : (Icons.check_circle_outline, muted, '');
    return PlainRow(
      leading: Icon(icon, size: 22, color: color),
      title: r.title,
      titleLines: 3,
      state: state,
      stateColor: color,
      detail: [
        '#${r.number}',
        whoText(context, r.author, mine: r.mine),
        if (_issues) whenText(context, r.updated),
      ].join(' · '),
      trailing: Semantics(
        label: l.text(
          '${r.talk} komentar',
          r.talk == 1 ? '1 comment' : '${r.talk} comments',
        ),
        child: ExcludeSemantics(
          child: Row(
            children: [
              Icon(Icons.mode_comment_outlined, size: 16, color: muted),
              const SizedBox(width: 4),
              Text('${r.talk}', style: rowDetail(context)),
            ],
          ),
        ),
      ),
      onTap: () => _openRow(r),
    );
  }

  Widget _results(BuildContext context) => FutureBuilder(
    future: _found,
    builder: (context, answer) {
      final waiting = answer.connectionState != ConnectionState.done;
      final rows = answer.data;
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          if (waiting)
            const Padding(
              padding: EdgeInsets.all(48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (answer.hasError)
            EmptyMessage(
              uiErrorText(context, answer.error!),
              icon: Icons.error_outline,
            )
          else if (rows!.isEmpty)
            EmptyMessage(
              context.uiText('Tidak ada yang cocok', 'Nothing matches'),
              icon: Icons.search_off,
            )
          else
            for (final r in rows) _row(context, r),
        ],
      );
    },
  );
}
