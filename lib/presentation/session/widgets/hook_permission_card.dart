import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/services/terminal/screen_reader.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_permission.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/session/widgets/menu_card.dart';

/// The permission card, with data and answers from the PC hook.
class HookPermissionCard extends StatefulWidget {
  const HookPermissionCard({
    super.key,
    required this.permission,
    required this.agentName,
    this.compact = false,
    this.maxHeight,
  });
  final AgentPermission permission;
  final String agentName;
  final bool compact;
  final double? maxHeight;

  @override
  State<HookPermissionCard> createState() => _HookPermissionCardState();
}

class _HookPermissionCardState extends State<HookPermissionCard> {
  Timer? _clock;
  bool _acknowledged = false;

  void _acknowledgeIfVisible() {
    if (!mounted ||
        _acknowledged ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed ||
        ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final top = box.localToGlobal(Offset.zero).dy;
    if (top + box.size.height <= 0 ||
        top >= MediaQuery.sizeOf(context).height) {
      return;
    }
    _acknowledged = true;
    context.read<TerminalCubit>().acknowledgePermission(widget.permission);
  }

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        _acknowledgeIfVisible();
        setState(() {});
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _acknowledgeIfVisible();
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _answer(String decision) async {
    try {
      await context.read<TerminalCubit>().answerPermission(
        widget.permission,
        decision,
      );
    } on Object catch (error) {
      if (mounted) showFailure(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final client = context.watch<TerminalCubit>();
    final p = widget.permission;
    final now = DateTime.now().millisecondsSinceEpoch;
    final sending = client.state.answeringPermissions.contains(p.permissionId);
    final enabled = client.state.connected && p.actionableAt(now) && !sending;
    final seconds = ((p.deadlineMs - now) / 1000).ceil().clamp(0, 999);
    final clock =
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    final status = sending
        ? context.uiText('Mengirim jawaban…', 'Sending your answer…')
        : seconds == 0
        ? context.uiText(
            'Waktu habis. Periksa pertanyaan di Terminal.',
            'Time ran out. Check the question in the terminal.',
          )
        : context.uiText('Sisa waktu $clock', 'Time left $clock');
    final labels = [
      for (final option in p.options) option == 'allow' ? 'Allow' : 'Deny',
    ];
    if (widget.compact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (p.command.isNotEmpty)
            Text(
              p.command,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
            ),
          const SizedBox(height: 4),
          Text(
            status,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              for (final option in p.options)
                if (option == 'allow')
                  FilledButton(
                    onPressed: enabled
                        ? () => unawaited(_answer(option))
                        : null,
                    child: Text(context.uiText('Izinkan', 'Allow')),
                  )
                else if (option == 'deny')
                  TextButton(
                    onPressed: enabled
                        ? () => unawaited(_answer(option))
                        : null,
                    child: Text(context.uiText('Tolak', 'Deny')),
                  ),
            ],
          ),
        ],
      );
    }
    return MenuCard(
      menu: ScreenMenu(
        '',
        labels,
        0,
        tool: p.tool,
        command: p.command,
        reason: [p.reason, p.cwd, status].where((s) => s.isNotEmpty).join('\n'),
      ),
      agentName: widget.agentName,
      detail: '',
      enabled: enabled,
      maxHeight: widget.maxHeight,
      onChoose: (index) => unawaited(_answer(p.options[index])),
    );
  }
}
