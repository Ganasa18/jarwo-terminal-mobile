import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/document_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/core/components/code/code_view.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/load_cubit.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';

Future<void> openDocument(BuildContext context, String name, String file) =>
    context.router.push<void>(DocumentRoute(name: name, file: file));

/// A blueprint document (PRD.md, USER_FLOW.md…) read from the PC.
@RoutePage()
class DocumentScreen extends StatelessWidget {
  const DocumentScreen({super.key, required this.name, required this.file});
  final String name, file;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) {
      final pipeline = context.read<PipelineCubit>();
      return DocumentCubit(
        pipeline.api,
        root: pipeline.state.root,
        name: name,
        file: file,
      )..load();
    },
    child: const _Document(),
  );
}

class _Document extends StatelessWidget {
  const _Document();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.read<DocumentCubit>().file),
      actions: [
        IconButton(
          tooltip: context.uiText('Muat ulang', 'Reload'),
          onPressed: context.read<DocumentCubit>().load,
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: BlocBuilder<DocumentCubit, LoadState<String>>(
      builder: (context, state) {
        if (state is Failed<String>) {
          return EmptyMessage(
            uiErrorText(context, state.error),
            icon: Icons.error_outline,
          );
        }
        if (state is! Ready<String>) {
          return const Center(child: CircularProgressIndicator());
        }
        final text = state.data;
        if (text.trim().isEmpty) {
          return EmptyMessage(
            context.uiText('Dokumen kosong.', 'The document is empty.'),
            icon: Icons.description_outlined,
          );
        }
        return SelectionArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
            children: [
              MarkdownBody(
                data: text,
                softLineBreak: true,
                builders: {'pre': MarkdownCodeBuilder()},
                styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context))
                    .copyWith(
                      blockquote: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      blockquoteDecoration: quoteDecoration(
                        Theme.of(context).colorScheme,
                      ),
                      blockquotePadding: const EdgeInsets.fromLTRB(
                        14,
                        10,
                        14,
                        10,
                      ),
                    ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

/// Opens [file] without waiting for it; for buttons.
void readDocument(BuildContext context, String name, String file) =>
    unawaited(openDocument(context, name, file));
