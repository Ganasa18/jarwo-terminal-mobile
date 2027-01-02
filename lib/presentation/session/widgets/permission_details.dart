import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_permission.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/theme/app_text.dart';

/// A command that can delete or publish work is asked about once more.
Future<bool> confirmRisky(BuildContext context, String command) async {
  if (!isSensitiveCommand(command)) return true;
  final sure = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      icon: const Icon(Icons.warning_amber_rounded),
      title: Text(
        context.uiText('Izinkan perintah berisiko?', 'Allow a risky command?'),
      ),
      content: Text(
        context.uiText(
          'Perintah ini bisa menghapus pekerjaan atau mengirimnya keluar PC. Pastikan isinya benar.\n\n$command',
          'This command can delete work or publish it from the PC. Make sure it is right.\n\n$command',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialog).pop(false),
          child: Text(context.uiText('Batal', 'Cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialog).pop(true),
          child: Text(context.uiText('Ya, izinkan', 'Yes, allow')),
        ),
      ],
    ),
  );
  return sure == true;
}

/// One request in full: the command, who asks, and what it could change.
class PermissionDetails extends StatelessWidget {
  const PermissionDetails(this.permission, {super.key});
  final AgentPermission permission;

  @override
  Widget build(BuildContext context) {
    final p = permission;
    final scheme = Theme.of(context).colorScheme;
    final state = context.watch<TerminalCubit>().state;
    final session = state.session(p.sessionId);
    final agent = session == null
        ? ''
        : state.agent(session.agent)?.name ?? session.agent;
    final workspace = session?.projectName ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _CommandBlock(permission: p),
        const SizedBox(height: 8),
        _Fact(context.uiText('Agen', 'Agent'), agent.isEmpty ? '—' : agent),
        _Fact(
          context.uiText('Workspace', 'Workspace'),
          workspace.isEmpty ? '—' : workspace,
        ),
        _Fact(
          context.uiText('Akses', 'Access'),
          context.uiText('Hanya permintaan ini', 'This request only'),
        ),
        const SizedBox(height: 16),
        Text(
          context.uiText('Yang bisa berubah', 'What could change'),
          style: AppText.heading,
        ),
        const SizedBox(height: 6),
        Text(
          _impact(context, p),
          style: TextStyle(color: scheme.onSurfaceVariant),
        ),
        if (isSensitiveCommand(p.command)) ...[
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.warning_amber_rounded, color: scheme.error, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.uiText(
                    'Perintah ini berisiko. Izinkan akan meminta konfirmasi sekali lagi.',
                    'This command is risky. Allowing it asks you to confirm once more.',
                  ),
                  style: TextStyle(color: scheme.error),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  String _impact(BuildContext context, AgentPermission p) {
    final tool = p.tool.toLowerCase();
    if (const ['read', 'grep', 'glob', 'ls', 'notebookread'].contains(tool)) {
      return context.uiText(
        'Hanya membaca file di PC. Tidak ada yang diubah.',
        'Only reads files on the PC. Nothing is changed.',
      );
    }
    if (const ['edit', 'write', 'multiedit', 'notebookedit'].contains(tool)) {
      return context.uiText(
        'Mengubah atau membuat file di workspace ini. Tidak membuat commit atau push.',
        'Changes or creates files in this workspace. It does not commit or push.',
      );
    }
    if (const ['webfetch', 'websearch'].contains(tool)) {
      return context.uiText(
        'Mengakses internet dari PC.',
        'Reaches the internet from the PC.',
      );
    }
    return context.uiText(
      'Menjalankan perintah di PC dengan akses agen ini. Perintah bisa mengubah atau menghapus file di workspace.',
      'Runs a command on the PC with this agent’s access. It can change or delete files in the workspace.',
    );
  }
}

class _CommandBlock extends StatelessWidget {
  const _CommandBlock({required this.permission});
  final AgentPermission permission;

  @override
  Widget build(BuildContext context) {
    final p = permission;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.terminal, size: 18, color: scheme.onSurfaceVariant),
              const SizedBox(width: 8),
              Text(
                p.tool,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          if (p.command.isNotEmpty) ...[
            const SizedBox(height: 10),
            SelectableText(
              p.command,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
            ),
          ],
          if (p.cwd.isNotEmpty) ...[
            const Divider(height: 24),
            Text(
              p.cwd,
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);
  final String label, value;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Row(
        children: [
          Text(label, style: TextStyle(color: scheme.onSurfaceVariant)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
