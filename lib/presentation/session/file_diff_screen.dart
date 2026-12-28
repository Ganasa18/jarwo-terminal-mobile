import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/session/file_diff_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/code/code_view.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/load_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';

@RoutePage()
class FileDiffScreen extends StatelessWidget {
  const FileDiffScreen({
    super.key,
    required this.sessionId,
    required this.path,
    required this.onDraft,
  });
  final String sessionId, path;
  final void Function(String? path, bool proceed) onDraft;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) => FileDiffCubit(
      context.read<TerminalCubit>(),
      session: sessionId,
      path: path,
    )..load(),
    child: BlocBuilder<FileDiffCubit, LoadState<Json>>(builder: _page),
  );

  void _draft(BuildContext context, bool proceed) {
    context.router.pop();
    onDraft(path, proceed);
  }

  Widget _page(BuildContext context, LoadState<Json> state) {
    final data = state is Ready<Json> ? state.data : null;
    final lines = diffLines(data == null ? '' : text(data, 'patch'));
    return Scaffold(
      appBar: AppBar(title: Text(path, style: const TextStyle(fontSize: 14))),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: state is Loading
                  ? const Center(child: CircularProgressIndicator())
                  : state is Failed<Json>
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(20),
                            child: Text('${state.error}'),
                          ),
                          TextButton(
                            onPressed: context.read<FileDiffCubit>().load,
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
                                language: languageOf(path),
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
            if (state is Ready)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _draft(context, false),
                        child: Text(
                          context.uiText('Minta ubah…', 'Request changes…'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton(
                        onPressed: () => _draft(context, true),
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
