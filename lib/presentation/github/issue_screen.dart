import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/github/github_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/github/issue_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/load_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/github/github.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/github/widgets/github_ui.dart';
import 'package:jarwo_terminal_mobile/presentation/github/widgets/pull_sheets.dart';
import 'package:jarwo_terminal_mobile/presentation/github/widgets/write_bar.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/main_header.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// One issue and what was said about it.
@RoutePage()
class IssueScreen extends StatefulWidget {
  const IssueScreen({super.key, required this.number});
  final int number;

  @override
  State<IssueScreen> createState() => _IssueScreenState();
}

class _IssueScreenState extends State<IssueScreen> {
  late final _issue = IssueCubit(
    context.read<TerminalCubit>(),
    context.read<GithubCubit>().state.root,
    widget.number,
  );

  @override
  void dispose() {
    unawaited(_issue.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<IssueCubit, LoadState<GithubIssue>>(
        bloc: _issue,
        builder: (context, state) {
          final issue = state is Ready<GithubIssue> ? state.data : null;
          return Scaffold(
            appBar: AppBar(
              titleSpacing: 0,
              title: TwoLineTitle(
                'Issue #${widget.number}',
                workspaceName(
                  context,
                  context.watch<TerminalCubit>().state,
                  _issue.root,
                ),
              ),
              actions: [if (issue != null) LinkMenu(url: issue.url)],
            ),
            bottomNavigationBar: issue == null
                ? null
                : WriteBar(onSend: _issue.comment),
            body: switch (state) {
              Ready(:final data) => RefreshIndicator(
                onRefresh: _issue.load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  children: _talk(context, data),
                ),
              ),
              Failed(:final error) => Center(
                child: EmptyMessage(
                  uiErrorText(context, error),
                  icon: Icons.error_outline,
                ),
              ),
              _ => const Center(child: CircularProgressIndicator()),
            },
          );
        },
      );

  List<Widget> _talk(BuildContext context, GithubIssue i) {
    final l = context.interfaceLanguage;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 6, 4, 4),
        child: Text(i.row.title, style: pageTitle),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: i.row.open
            ? FactRow(
                Icons.radio_button_checked,
                AppColors.ink(context, AppColors.done),
                [l.text('Terbuka', 'Open'), ...i.labels].join(' · '),
              )
            : FactRow(
                Icons.check_circle_outline,
                muted,
                [l.text('Ditutup', 'Closed'), ...i.labels].join(' · '),
              ),
      ),
      SaidRow(
        author: i.body.author,
        mine: i.body.mine,
        at: i.body.at,
        text: i.body.body.isEmpty
            ? l.text('_Tanpa penjelasan._', '_No description._')
            : i.body.body,
      ),
      for (final c in i.comments) ...[const Divider(height: 1), SaidRow.of(c)],
    ];
  }
}
