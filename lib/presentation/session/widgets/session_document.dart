import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/core/components/empty/empty_message.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/session_review.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/session_review.dart';

/// The Ringkasan or File view of a session, from what the page loaded.
class SessionDocument extends StatelessWidget {
  const SessionDocument({
    super.key,
    required this.summary,
    required this.sessionId,
    required this.items,
    required this.markdown,
    required this.truncated,
    required this.files,
    required this.capabilities,
    required this.loading,
    required this.error,
    required this.onRetry,
    required this.onDraft,
  });

  /// Ringkasan when true, File otherwise.
  final bool summary;
  final String sessionId, markdown;
  final List<ChatItem> items;
  final bool truncated, loading;
  final List files;
  final Set<String> capabilities;
  final String? error;
  final VoidCallback onRetry;
  final void Function(String? path, bool proceed) onDraft;

  @override
  Widget build(BuildContext context) {
    if (summary) {
      return SessionSummary(
        tasks: sessionTasks(items),
        markdown: markdown,
        truncated: truncated,
        loading: loading,
        error: error,
        onRetry: onRetry,
      );
    }
    if (!capabilities.contains('files')) {
      return Center(
        child: EmptyMessage(
          context.uiText(
            'Fitur ini memerlukan pembaruan protokol Remote HP di Buddy. Terminal tetap bisa digunakan.',
            'Update Buddy on the PC to use this feature. You can still use the terminal.',
          ),
        ),
      );
    }
    if (loading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text(
              context.uiText('Memuat data dari PC…', 'Loading from the PC…'),
            ),
          ],
        ),
      );
    }
    if (error case final error?) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EmptyMessage(error),
            TextButton(
              onPressed: onRetry,
              child: Text(context.uiText('Coba lagi', 'Try again')),
            ),
          ],
        ),
      );
    }
    return SessionFiles(
      sessionId: sessionId,
      changes: files,
      canDiff: capabilities.contains('file_diff'),
      onDraft: onDraft,
    );
  }
}
