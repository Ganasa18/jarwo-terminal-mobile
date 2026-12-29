import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/components/banner/connection_banner.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_permission.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/main/widgets/main_header.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/permission_details.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// One hook request in full: who asks, what runs where, what it could
/// change and how long it stays open. Answers go once through the PC's
/// one-shot hook; nothing is queued or resent.
@RoutePage()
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
    if (decision == 'allow' && !await confirmRisky(context, p.command)) return;
    if (!mounted) return;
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
                        PermissionDetails(p),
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
              const Icon(Icons.timer_outlined, size: 18, color: AppColors.ask),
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
