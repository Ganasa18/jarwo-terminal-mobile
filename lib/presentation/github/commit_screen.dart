import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/bloc/github/pull_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/domain/models/github/github.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/github/widgets/file_rows.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';

/// What one commit changed.
@RoutePage()
class CommitScreen extends StatefulWidget {
  const CommitScreen({super.key, required this.pull, required this.commit});
  final PullCubit pull;
  final PullCommit commit;

  @override
  State<CommitScreen> createState() => _CommitScreenState();
}

class _CommitScreenState extends State<CommitScreen> {
  late Future<List<PatchFile>> _files = _load();

  Future<List<PatchFile>> _load() => widget.pull.commitFiles(widget.commit.sha);

  @override
  Widget build(BuildContext context) {
    final c = widget.commit;
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TwoLineTitle(
          'Commit ${c.short}',
          'Pull request #${widget.pull.number}',
        ),
      ),
      body: FutureBuilder(
        future: _files,
        builder: (context, answer) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 4),
              child: Text(c.title, style: pageTitle),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text:
                          '${c.author} · ${dayText(context, c.at)} '
                          '${clockText(context, c.at)} · ',
                    ),
                    ...countSpans(context, c.add, c.del),
                  ],
                ),
                style: rowDetail(context),
              ),
            ),
            if (answer.connectionState != ConnectionState.done)
              const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (answer.hasError) ...[
              EmptyMessage(
                uiErrorText(context, answer.error!),
                icon: Icons.error_outline,
              ),
              TextButton(
                onPressed: () => setState(() {
                  _files = _load();
                }),
                child: Text(context.uiText('Coba lagi', 'Try again')),
              ),
            ] else
              FileRows(
                files: answer.data!,
                onOpen: (at) => unawaited(
                  context.router.push<void>(
                    PatchRoute(files: answer.data!, at: at),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
