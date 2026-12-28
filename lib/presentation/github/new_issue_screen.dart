import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/github/github_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/list/plain_list.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/github/widgets/write_bar.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/main_header.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';

@RoutePage()
class NewIssueScreen extends StatefulWidget {
  const NewIssueScreen({super.key});

  @override
  State<NewIssueScreen> createState() => _NewIssueScreenState();
}

class _NewIssueScreenState extends State<NewIssueScreen> {
  final _title = TextEditingController(), _text = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _title.dispose();
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() => _sending = true);
    try {
      final number = await context.read<GithubCubit>().newIssue(
        _title.text.trim(),
        _text.text.trim(),
      );
      if (!mounted) return;
      unawaited(context.router.replace(IssueRoute(number: number)));
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      showFailure(context, error);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      titleSpacing: 0,
      title: TwoLineTitle(
        context.uiText('Issue baru', 'New issue'),
        workspaceName(
          context,
          context.watch<TerminalCubit>().state,
          context.watch<GithubCubit>().state.root,
        ),
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        NoteField(
          controller: _title,
          hint: context.uiText('Judul', 'Title'),
          autofocus: true,
          lines: 1,
        ),
        const SizedBox(height: 12),
        NoteField(
          controller: _text,
          hint: context.uiText(
            'Penjelasan, boleh kosong',
            'Description, may be empty',
          ),
          lines: 6,
        ),
        const SizedBox(height: 16),
        ListenableBuilder(
          listenable: _title,
          builder: (context, _) => FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
            onPressed: _sending || _title.text.trim().isEmpty
                ? null
                : () => unawaited(_send()),
            child: BusyLabel(
              context.uiText('Buat issue', 'Create issue'),
              busy: _sending,
            ),
          ),
        ),
      ],
    ),
  );
}
