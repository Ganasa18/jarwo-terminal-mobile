import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/activity/decision_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/components/badge/agent_badge.dart';
import 'package:jarwo_terminal_mobile/core/components/label/section_label.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/injection/injector.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/usage/token_usage_screen.dart';
import 'package:jarwo_terminal_mobile/routing/route.gr.dart';

/// The paired PC: address, usage, reconnect, pair another, forget.
void showPcDetails(BuildContext context) {
  final client = context.read<TerminalCubit>();
  final state = client.state;
  final duration = state.sessions.fold<int>(
    0,
    (sum, s) => sum + (s.lastMs - s.startedMs).clamp(0, 1 << 53),
  );
  final handoffs = state.sessions.fold<int>(
    0,
    (sum, s) => sum + (s.chain.length - 1).clamp(0, 10000),
  );
  unawaited(
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                state.pc,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              SelectableText(state.url, style: const TextStyle(fontSize: 12)),
              const SizedBox(height: 16),
              Row(
                children: [
                  _Metric(
                    '${state.sessions.length}',
                    sheetContext.uiText('Sesi', 'Sessions'),
                  ),
                  const SizedBox(width: 8),
                  _Metric(
                    '${(duration / 3600000).toStringAsFixed(1)} '
                    '${sheetContext.uiText('j', 'h')}',
                    sheetContext.uiText('Rentang sesi', 'Session time'),
                  ),
                  const SizedBox(width: 8),
                  _Metric(
                    '$handoffs',
                    sheetContext.uiText('Pindah agen', 'Handoffs'),
                  ),
                ],
              ),
              if (state.capabilities.contains('tokens')) ...[
                SectionLabel(
                  sheetContext.uiText('TOKEN 30 HARI', 'TOKENS IN 30 DAYS'),
                  trailing: sheetContext.uiText(
                    'semua CLI di PC',
                    'all PC CLIs',
                  ),
                ),
                const TokenSummary(),
              ] else ...[
                SectionLabel(
                  sheetContext.uiText('PEMAKAIAN', 'USAGE'),
                  trailing: sheetContext.uiText('dari PC', 'from PC'),
                ),
                if (state.usage.isEmpty)
                  Text(
                    sheetContext.uiText(
                      'Data pemakaian belum tersedia dari PC.',
                      'Usage data is unavailable from your PC.',
                    ),
                    style: const TextStyle(fontSize: 12),
                  )
                else
                  for (final u in state.usage) _UsageRow(u, state),
              ],
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  unawaited(client.retryNow());
                },
                child: Text(
                  sheetContext.uiText('Sambungkan ulang', 'Reconnect'),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  unawaited(context.router.push<void>(const PairRoute()));
                },
                child: Text(
                  sheetContext.uiText('Pasangkan PC lain', 'Pair another PC'),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(sheetContext);
                  unawaited(client.forget());
                  inject<DecisionCubit>().clear();
                },
                child: Text(
                  sheetContext.uiText(
                    'Lupakan pairing di HP',
                    'Forget this PC on your phone',
                  ),
                ),
              ),
              Text(
                sheetContext.uiText(
                  'Untuk mencabut token sepenuhnya, hapus HP ini dari Remote HP di Buddy.',
                  'To revoke the token, remove this phone from Remote HP in Buddy.',
                ),
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric(this.value, this.label);
  final String value, label;
  @override
  Widget build(BuildContext context) => Expanded(
    child: Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(label, style: const TextStyle(fontSize: 11)),
          ],
        ),
      ),
    ),
  );
}

class _UsageRow extends StatelessWidget {
  const _UsageRow(this.usage, this.state);
  final Json usage;
  final TerminalState state;
  @override
  Widget build(BuildContext context) {
    final id = text(usage, 'agent');
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: AgentBadge(id: id, profile: state.agent(id)),
      title: Text(
        state.agent(id)?.name ?? id,
        style: const TextStyle(fontSize: 13),
      ),
      subtitle: Text(
        context.uiText(
          '5 jam: ${usage['fiveHour'] ?? '—'}% · minggu: ${usage['week_percent'] ?? '—'}%',
          '5 hours: ${usage['fiveHour'] ?? '—'}% · week: ${usage['week_percent'] ?? '—'}%',
        ),
        style: const TextStyle(fontSize: 11),
      ),
    );
  }
}
