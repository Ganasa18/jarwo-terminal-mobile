import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/bloc/session/session_state.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/components/status/status_dot.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/main_header.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// A view of the session the menu can switch to: id, icon, label.
typedef SessionViewItem = (SessionView, IconData, String);

String _sessionStatus(
  BuildContext context,
  TerminalState state,
  TerminalSession session,
) {
  if (!state.connected) {
    return context.uiText('Menyambungkan…', 'Connecting…');
  }
  return switch (session.status) {
    'ask' => context.uiText('Menunggu jawaban', 'Waiting for an answer'),
    'busy' => context.uiText('Bekerja', 'Working'),
    _ =>
      session.alive
          ? context.uiText('Kendali jarak jauh', 'Remote control')
          : context.uiText('Sesi berhenti', 'Session stopped'),
  };
}

/// The session page's bar: title, status dot, and the menu of views and
/// actions. [onAction] gets `view:<name>`, `handoff`, `forget`, `stop` or
/// `resume`.
PreferredSizeWidget sessionAppBar(
  BuildContext context, {
  required TerminalState state,
  required TerminalSession session,
  required String agentName,
  required bool busy,
  required bool pending,
  required List<SessionViewItem> views,
  required SessionView tab,
  required ValueChanged<String> onAction,
  VoidCallback? openTerminal,
  Widget? leading,
  Widget? sessionMenu,
}) {
  final scheme = Theme.of(context).colorScheme;
  final projectName = session.projectName;
  final status = _sessionStatus(context, state, session);
  final chat = openTerminal != null;
  final title = state.sessionTitle(session, english: context.english);
  final fallback = projectName.isNotEmpty ? projectName : agentName;
  final needsReply =
      state.connected &&
      session.alive &&
      (session.status == 'ask' ||
          state.permissionFor(session.id)?.options.isNotEmpty == true);
  final menu = PopupMenuButton<String>(
    tooltip: context.uiText(
      'Tampilan dan aksi sesi',
      'Session views and actions',
    ),
    enabled: !pending,
    position: PopupMenuPosition.under,
    onSelected: onAction,
    itemBuilder: (_) => [
      if (chat)
        PopupMenuItem(
          enabled: false,
          child: Text(
            [
              agentName,
              state.pc,
              session.branch,
              if (session.alive && state.connected) status,
            ].where((v) => v.isNotEmpty).join(' · '),
          ),
        ),
      for (final (view, icon, label) in views)
        PopupMenuItem(
          value: 'view:${view.name}',
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(icon),
            title: Text(label),
            trailing: tab == view ? const Icon(Icons.check, size: 19) : null,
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
          leading: Icon(session.alive ? Icons.stop_outlined : Icons.play_arrow),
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
    child: chat
        ? ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: ShellTitle(
              title: title.isNotEmpty && title != 'Terminal' ? title : fallback,
              subtitle: projectName.isEmpty ? state.pc : projectName,
              connection: needsReply
                  ? context.uiText('Butuh jawaban', 'Needs a reply')
                  : state.connected && !session.alive
                  ? status
                  : connectionText(context, state),
              connected: state.connected && session.alive && !needsReply,
              showChevron: true,
            ),
          )
        : null,
  );
  return AppBar(
    centerTitle: !chat,
    titleSpacing: 0,
    leading: leading,
    toolbarHeight: chat ? 64 : null,
    shape: chat
        ? Border(bottom: BorderSide(color: scheme.outlineVariant))
        : null,
    title: chat
        ? menu
        : ShellTitle(
            title: projectName.isNotEmpty
                ? projectName
                : title.isNotEmpty
                ? title
                : agentName,
            subtitle: state.pc.isEmpty ? status : '$status · ${state.pc}',
            connected: state.connected && session.alive && !needsReply,
          ),
    actions: [
      if (pending || (!chat && busy))
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 6),
          child: SizedBox.square(
            dimension: 22,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      if (chat) ...[
        ?sessionMenu,
        IconButton(
          tooltip: context.uiText('Buka terminal', 'Open terminal'),
          onPressed: pending ? null : openTerminal,
          icon: const Icon(Icons.terminal),
        ),
        const SizedBox(width: 4),
      ] else
        menu,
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
  const QueuedRow(this.message, {super.key, this.onDismiss});

  final String message;
  final VoidCallback? onDismiss;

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
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 14),
            ),
          ),
          const SizedBox(width: 8),
          // Its own width only: the rest of the row is the message's.
          Text(
            onDismiss == null
                ? context.uiText('Antre', 'Queued')
                : context.uiText('Belum terkonfirmasi', 'Unconfirmed'),
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
          if (onDismiss != null)
            IconButton(
              tooltip: context.uiText(
                'Sembunyikan status di HP',
                'Dismiss status on phone',
              ),
              icon: const Icon(Icons.close, size: 18),
              onPressed: onDismiss,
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
      border: Border.all(color: AppColors.ask.withValues(alpha: .55)),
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
