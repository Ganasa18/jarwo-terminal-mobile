import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:jarwo_terminal_mobile/core/components/code/code_view.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/pipeline/pipeline_repository.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/routing/route.dart';

Future<void> openDocument(BuildContext context, String name, String file) =>
    Navigator.of(context).push<void>(AppRoutes.document(context, name, file));

/// A blueprint document (PRD.md, USER_FLOW.md…) read from the PC.
class DocumentScreen extends StatefulWidget {
  const DocumentScreen({
    super.key,
    required this.api,
    required this.root,
    required this.name,
    required this.file,
  });
  final PipelineRepository api;
  final String root, name, file;

  @override
  State<DocumentScreen> createState() => _DocumentScreenState();
}

class _DocumentScreenState extends State<DocumentScreen> {
  late Future<String> _text = _load();

  Future<String> _load() =>
      widget.api.document(widget.root, widget.name, widget.file);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.file),
      actions: [
        IconButton(
          tooltip: context.uiText('Muat ulang', 'Reload'),
          onPressed: () => setState(() => _text = _load()),
          icon: const Icon(Icons.refresh),
        ),
      ],
    ),
    body: FutureBuilder<String>(
      future: _text,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return EmptyMessage(
            uiErrorText(context, snap.error!),
            icon: Icons.error_outline,
          );
        }
        final text = snap.data ?? '';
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
