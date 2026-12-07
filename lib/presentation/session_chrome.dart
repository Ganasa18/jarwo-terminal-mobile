import 'package:flutter/material.dart';

import '../bloc/terminal_cubit.dart';
import '../domain/models.dart';
import '../l10n/interface_language.dart';
import '../theme/terminal_theme.dart';
import 'widgets.dart';

/// A view of the session the menu can switch to: id, icon, label.
typedef SessionView = (int, IconData, String);

/// The session page's bar: title, status dot, and the menu of views and
/// actions. [onAction] gets `view:<n>`, `handoff`, `forget`, `stop` or
/// `resume`.
PreferredSizeWidget sessionAppBar(
  BuildContext context, {
  required TerminalState state,
  required TerminalSession session,
  required String agentName,
  required bool busy,
  required bool pending,
  required List<SessionView> views,
  required int tab,
  required ValueChanged<String> onAction,
}) {
  final scheme = Theme.of(context).colorScheme;
  final projectName = session.projectName;
  final status = !state.connected
      ? context.uiText('Menyambungkan…', 'Connecting…')
      : switch (session.status) {
          'ask' => context.uiText('Menunggu jawaban', 'Waiting for an answer'),
          'busy' => context.uiText('Bekerja', 'Working'),
          _ =>
            session.alive
                ? context.uiText('Kendali jarak jauh', 'Remote control')
                : context.uiText('Sesi berhenti', 'Session stopped'),
        };
  return AppBar(
    centerTitle: true,
    titleSpacing: 0,
    title: Column(
      children: [
        Text(
          projectName.isNotEmpty
              ? projectName
              : session.title.isNotEmpty && session.title != 'Terminal'
              ? session.title
              : context.uiText(
                  'Agen terminal $agentName',
                  '$agentName terminal agent',
                ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: !state.connected || !session.alive
                    ? scheme.outline
                    : session.status == 'ask'
                    ? JarwoColors.ask
                    : JarwoColors.done,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                state.pc.isEmpty ? status : '$status · ${state.pc}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ],
    ),
    actions: [
      if (busy || pending)
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: Center(
            child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ),
        ),
      PopupMenuButton<String>(
        tooltip: context.uiText(
          'Tampilan dan aksi sesi',
          'Session views and actions',
        ),
        enabled: !pending,
        onSelected: onAction,
        itemBuilder: (_) => [
          for (final (view, icon, label) in views)
            PopupMenuItem(
              value: 'view:$view',
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(icon),
                title: Text(label),
                trailing: tab == view
                    ? const Icon(Icons.check, size: 19)
                    : null,
              ),
            ),
          const PopupMenuDivider(),
          PopupMenuItem(
            value: 'handoff',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.swap_horiz),
              title: Text(
                context.uiText(
                  'Lanjutkan di agen lain',
                  'Continue with another agent',
                ),
              ),
            ),
          ),
          PopupMenuItem(
            value: session.alive ? 'stop' : 'resume',
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                session.alive ? Icons.stop_outlined : Icons.play_arrow,
              ),
              title: Text(
                session.alive
                    ? context.uiText('Hentikan sesi', 'Stop session')
                    : context.uiText('Lanjutkan sesi', 'Resume session'),
              ),
            ),
          ),
          if (state.capabilities.contains('forget'))
            PopupMenuItem(
              value: 'forget',
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.delete_outline),
                title: Text(context.uiText('Hapus sesi', 'Delete session')),
              ),
            ),
        ],
      ),
    ],
  );
}

/// Buddy says the agent asks, but no question shows: `terminal`, `send`,
/// or null to cancel.
Future<String?> confirmAsking(BuildContext context) => showDialog<String>(
  context: context,
  builder: (dialogContext) => AlertDialog(
    title: Text(
      dialogContext.uiText(
        'Agen mungkin masih menunggu jawaban',
        'The agent may still be waiting for an answer',
      ),
    ),
    content: Text(
      dialogContext.uiText(
        'Buddy mencatat agen meminta jawaban, tapi pertanyaannya tidak '
            'terlihat di sini. Kalau pertanyaan itu masih terbuka di terminal, '
            'Enter dari pesan ini bisa ikut menjawabnya.',
        'Buddy detected that the agent asked a question. If the question '
            'is still open in the terminal, sending this message could answer it.',
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(dialogContext, 'terminal'),
        child: Text(dialogContext.uiText('Lihat terminal', 'View terminal')),
      ),
      TextButton(
        onPressed: () => Navigator.pop(dialogContext),
        child: Text(dialogContext.uiText('Batal', 'Cancel')),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(dialogContext, 'send'),
        child: Text(dialogContext.uiText('Tetap kirim', 'Send anyway')),
      ),
    ],
  ),
);

Future<bool> confirmStop(BuildContext context) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.uiText('Hentikan sesi?', 'Stop session?')),
        content: Text(
          dialogContext.uiText(
            'Proses CLI di PC akan dihentikan.',
            'This will stop the CLI process on the PC.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(dialogContext.uiText('Batal', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(dialogContext.uiText('Hentikan', 'Stop')),
          ),
        ],
      ),
    ) ==
    true;

/// A message waiting for the agent's turn to end, above the chat field.
class QueuedRow extends StatelessWidget {
  const QueuedRow(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(Icons.schedule, size: 16, color: scheme.onSurfaceVariant),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            context.uiText('Antre', 'Queued'),
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// An ask the screen shows no numbered menu for: answer in the terminal.
class AskHint extends StatelessWidget {
  const AskHint({
    super.key,
    required this.detail,
    required this.onOpenTerminal,
  });

  final String detail;
  final VoidCallback onOpenTerminal;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
    padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
    decoration: BoxDecoration(
      border: Border.all(color: JarwoColors.ask.withValues(alpha: .55)),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        const StatusDot('ask'),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            detail.isEmpty
                ? context.uiText(
                    'Agen minta izin',
                    'The agent is asking for permission',
                  )
                : detail,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        TextButton(onPressed: onOpenTerminal, child: const Text('Terminal')),
      ],
    ),
  );
}
