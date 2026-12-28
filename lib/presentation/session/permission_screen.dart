import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/components/banner/connection_banner.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_permission.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/main_header.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// One hook request in full: who asks, what runs where, what it could
/// change and how long it stays open. Answers go once through the PC's
/// one-shot hook; nothing is queued or resent.
class PermissionScreen extends StatefulWidget {
  const PermissionScreen({
    super.key,
    required this.sessionId,
    required this.permissionId,
  });
  final String sessionId, permissionId;

  @override
  State<PermissionScreen> createState() => _PermissionScreenState();
}

class _PermissionScreenState extends State<PermissionScreen> {
  Timer? _clock;
  bool _acknowledged = false;

  /// What this page answered; the request disappears once the PC settles it.
  String _answered = '';

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  AgentPermission? _current(TerminalState state) {
    final p = state.permissionFor(widget.sessionId);
    return p?.permissionId == widget.permissionId ? p : null;
  }

  Future<void> _answer(AgentPermission p, String decision) async {
    if (decision == 'allow' && isSensitiveCommand(p.command)) {
      final sure = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          icon: const Icon(Icons.warning_amber_rounded),
          title: Text(
            context.uiText(
              'Izinkan perintah berisiko?',
              'Allow a risky command?',
            ),
          ),
          content: Text(
            context.uiText(
              'Perintah ini bisa menghapus pekerjaan atau mengirimnya keluar PC. Pastikan isinya benar.\n\n${p.command}',
              'This command can delete work or publish it from the PC. Make sure it is right.\n\n${p.command}',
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
      if (sure != true || !mounted) return;
    }
    try {
      await context.read<TerminalCubit>().answerPermission(p, decision);
      if (!mounted) return;
      setState(() => _answered = decision);
    } on Object catch (error) {
      if (mounted) showFailure(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TerminalCubit>().state;
    final p = _current(state);
    final session = state.session(widget.sessionId);
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (p != null && !_acknowledged && state.connected) {
      _acknowledged = true;
      // Shown in full: the PC may keep the hook open for the phone.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<TerminalCubit>().acknowledgePermission(p);
      });
    }
    final agent = session == null
        ? ''
        : state.agent(session.agent)?.name ?? session.agent;
    final workspace = session?.projectName ?? '';

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: ShellTitle(
          title: context.uiText('Permintaan izin', 'Permission request'),
          subtitle: [
            if (workspace.isNotEmpty) workspace,
            connectionText(context, state),
          ].join(' / '),
          connected: state.connected,
        ),
      ),
      body: SafeArea(
        child: p == null
            ? _Settled(answered: _answered)
            : Column(
                children: [
                  ConnectionBanner(state),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.gpp_maybe_outlined,
                              color: AppColors.ask,
                              size: 28,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                context.uiText(
                                  'Izinkan ${p.tool}?',
                                  'Allow ${p.tool}?',
                                ),
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          p.reason.isNotEmpty
                              ? p.reason
                              : context.uiText(
                                  '${agent.isEmpty ? 'Agen' : agent} meminta izin memakai ${p.tool}.',
                                  '${agent.isEmpty ? 'An agent' : agent} asks to use ${p.tool}.',
                                ),
                          style: const TextStyle(fontSize: 16),
                        ),
                        const SizedBox(height: 16),
                        _CommandBlock(permission: p),
                        const SizedBox(height: 8),
                        _Fact(
                          context.uiText('Agen', 'Agent'),
                          agent.isEmpty ? '—' : agent,
                        ),
                        _Fact(
                          context.uiText('Workspace', 'Workspace'),
                          workspace.isEmpty ? '—' : workspace,
                        ),
                        _Fact(
                          context.uiText('Akses', 'Access'),
                          context.uiText(
                            'Hanya permintaan ini',
                            'This request only',
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          context.uiText(
                            'Yang bisa berubah',
                            'What could change',
                          ),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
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
                              Icon(
                                Icons.warning_amber_rounded,
                                color: scheme.error,
                                size: 20,
                              ),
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
                    ),
                  ),
                  _Answer(
                    permission: p,
                    now: now,
                    sending: state.answeringPermissions.contains(
                      p.permissionId,
                    ),
                    connected: state.connected,
                    onAnswer: (decision) => unawaited(_answer(p, decision)),
                  ),
                ],
              ),
      ),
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
              style: const TextStyle(fontFamily: 'monospace', fontSize: 14),
            ),
          ],
          if (p.cwd.isNotEmpty) ...[
            const Divider(height: 24),
            Text(
              p.cwd,
              style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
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

class _Answer extends StatelessWidget {
  const _Answer({
    required this.permission,
    required this.now,
    required this.sending,
    required this.connected,
    required this.onAnswer,
  });
  final AgentPermission permission;
  final int now;
  final bool sending, connected;
  final ValueChanged<String> onAnswer;

  @override
  Widget build(BuildContext context) {
    final p = permission;
    final seconds = ((p.deadlineMs - now) / 1000).ceil().clamp(0, 99999);
    final enabled = connected && p.actionableAt(now) && !sending;
    final status = sending
        ? context.uiText('Mengirim jawaban…', 'Sending your answer…')
        : !connected
        ? context.uiText(
            'Menunggu koneksi ke PC untuk menjawab.',
            'Waiting for the PC connection to answer.',
          )
        : seconds == 0
        ? context.uiText(
            'Permintaan sudah kedaluwarsa.',
            'The request expired.',
          )
        : context.uiText(
            'Berakhir dalam ${seconds ~/ 60} mnt ${seconds % 60} dtk',
            'Expires in ${seconds ~/ 60} min ${seconds % 60} sec',
          );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.timer_outlined,
                size: 18,
                color: AppColors.ask,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  status,
                  style: const TextStyle(color: AppColors.ask),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (p.options.contains('deny'))
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: enabled ? () => onAnswer('deny') : null,
                    child: Text(context.uiText('Tolak', 'Deny')),
                  ),
                ),
              if (p.options.contains('deny') && p.options.contains('allow'))
                const SizedBox(width: 12),
              if (p.options.contains('allow'))
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    onPressed: enabled ? () => onAnswer('allow') : null,
                    child: Text(context.uiText('Izinkan sekali', 'Allow once')),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Settled extends StatelessWidget {
  const _Settled({required this.answered});
  final String answered;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            answered.isEmpty ? Icons.history : Icons.check_circle_outline,
            size: 40,
            color: answered.isEmpty ? null : AppColors.done,
          ),
          const SizedBox(height: 12),
          Text(
            switch (answered) {
              'allow' => context.uiText('Diizinkan.', 'Allowed.'),
              'deny' => context.uiText('Ditolak.', 'Denied.'),
              _ => context.uiText(
                'Permintaan ini sudah dijawab atau kedaluwarsa.',
                'This request was already answered or expired.',
              ),
            },
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: Text(context.uiText('Kembali', 'Back')),
          ),
        ],
      ),
    ),
  );
}
