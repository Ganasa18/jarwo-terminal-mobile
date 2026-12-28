import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/utils/error_text.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

class ConnectionBanner extends StatelessWidget {
  const ConnectionBanner(this.state, {super.key});
  final TerminalState state;
  @override
  Widget build(BuildContext context) {
    if (state.connected) return const SizedBox.shrink();
    if (state.syncedMs > 0 && state.phase != ConnectionPhase.unpaired) {
      return _Reconnecting(state);
    }
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(Icons.cloud_off_outlined, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                state.error == null
                    ? context.uiText(
                        'Menyambungkan ke PC…',
                        'Connecting to your PC…',
                      )
                    : uiErrorText(context, state.error!),
                style: const TextStyle(fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The link dropped after a sync: what is shown is as of [syncedMs], and
/// nothing typed is sent until the PC is back.
class _Reconnecting extends StatelessWidget {
  const _Reconnecting(this.state);
  final TerminalState state;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final at = DateTime.fromMillisecondsSinceEpoch(state.syncedMs);
    String two(int v) => v.toString().padLeft(2, '0');
    final time = '${two(at.hour)}:${two(at.minute)}';
    final compact =
        MediaQuery.sizeOf(context).width < 400 ||
        MediaQuery.textScalerOf(context).scale(14) > 16;
    final retry = context.uiText('Coba sekarang', 'Retry now');
    final retryNow = state.phase == ConnectionPhase.connecting
        ? null
        : () => unawaited(context.read<TerminalCubit>().retryNow());
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.ask.withValues(alpha: .12),
        border: Border.all(color: AppColors.ask.withValues(alpha: .5)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined, color: AppColors.ask),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.uiText(
                    'Menyambungkan ulang ke PC',
                    'Reconnecting to your PC',
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  context.uiText(
                    'Data terakhir dari $time. Pesan tidak dikirim sampai tersambung.',
                    'Last synced $time. Nothing is sent until it reconnects.',
                  ),
                  style: TextStyle(
                    fontSize: 12.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (compact)
            IconButton(
              tooltip: retry,
              onPressed: retryNow,
              icon: const Icon(Icons.refresh),
            )
          else
            TextButton(onPressed: retryNow, child: Text(retry)),
        ],
      ),
    );
  }
}
