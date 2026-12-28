import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/shared_file.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/file_card.dart';

/// Every document of a session: made by its agent, and sent from the phone.
class SessionDocuments extends StatefulWidget {
  const SessionDocuments({
    super.key,
    required this.actions,
    required this.request,
  });

  final FileActions actions;

  /// Asks the PC for `file_list`.
  final Future<Json> Function() request;

  @override
  State<SessionDocuments> createState() => _SessionDocumentsState();
}

class _SessionDocumentsState extends State<SessionDocuments> {
  late Future<Json> _list = widget.request();

  Future<void> _reload() async {
    final next = widget.request();
    setState(() => _list = next);
    try {
      await next;
    } on Object {
      // Shown by the builder.
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Json>(
    future: _list,
    builder: (context, snap) {
      if (snap.error case final error?) {
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              EmptyMessage(uiErrorText(context, error)),
              TextButton(
                onPressed: _reload,
                child: Text(context.uiText('Coba lagi', 'Try again')),
              ),
            ],
          ),
        );
      }
      if (!snap.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final agent = sharedFiles(snap.data!['agent']);
      final sent = sharedFiles(snap.data!['sent']);
      return RefreshIndicator(
        onRefresh: _reload,
        child: agent.isEmpty && sent.isEmpty
            ? LayoutBuilder(
                builder: (context, room) => ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    SizedBox(
                      height: room.maxHeight,
                      child: Center(
                        child: EmptyMessage(
                          context.uiText(
                            'Belum ada file. Dokumen dari agen dan yang kamu kirim muncul di sini.',
                            'No files yet. Documents from the agent and those you send appear here.',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 16),
                children: [
                  for (final (title, files) in [
                    (context.uiText('Dari agen', 'From the agent'), agent),
                    (
                      context.uiText('Dikirim dari HP', 'Sent from this phone'),
                      sent,
                    ),
                  ])
                    if (files.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      for (final file in files)
                        FileCard(file, widget.actions, boxed: false),
                    ],
                ],
              ),
      );
    },
  );
}
