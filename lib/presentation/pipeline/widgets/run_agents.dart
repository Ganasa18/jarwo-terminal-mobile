import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_log.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/presentation/pipeline/widgets/pipeline_ui.dart';

String _key(String root, String name) => 'orchestrate:$root:$name';

/// Starts or pauses the agents of one blueprint. How they run is set on the
/// PC: 0 is its number of workers.
Future<void> runAgents(
  BuildContext context,
  String root,
  String name, {
  required bool run,
}) => runPipelineAction(
  context,
  PipelineCaps.control,
  PipelineAction('pipeline_orchestrate', {
    'root': root,
    'name': name,
    'run': run,
    if (run) 'parallel': 0,
  }, key: _key(root, name)),
  label: run
      ? context.uiText('Jalankan', 'Run')
      : context.uiText('Jeda', 'Pause'),
  success: run
      ? context.uiText('Agen berjalan di PC.', 'Agents running on the PC.')
      : context.uiText(
          'Dijeda. Agen yang sedang bekerja menyelesaikan tugasnya dulu.',
          'Paused. Agents already at work finish their task first.',
        ),
);

/// Run, or Pause while they run. [on] are the blueprints it is for; [pick]
/// asks which one when there are more.
class RunButton extends StatelessWidget {
  const RunButton({
    super.key,
    required this.running,
    required this.on,
    this.pick,
    this.small = false,
  });

  /// The icon alone.
  final bool small;
  final bool running;
  final List<(String root, String name)> on;
  final Future<(String, String)?> Function(BuildContext context)? pick;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PipelineCubit>().state;
    final busy = on.any((b) => state.busy.contains(_key(b.$1, b.$2)));
    final can = state.canAct(PipelineCaps.control) && !busy && on.isNotEmpty;
    final press = can ? () => unawaited(_press(context)) : null;
    final label = Text(
      running
          ? context.uiText('Jeda', 'Pause')
          : context.uiText('Jalankan', 'Run'),
    );
    final icon = busy
        ? const BusyMark()
        : Icon(running ? Icons.pause : Icons.play_arrow, size: 20);
    if (small) {
      return IconButton.filledTonal(
        tooltip: label.data,
        iconSize: 26,
        padding: const EdgeInsets.all(13),
        onPressed: press,
        icon: busy
            ? const BusyMark()
            : Icon(running ? Icons.pause_rounded : Icons.play_arrow_rounded),
      );
    }
    return running
        ? FilledButton.tonalIcon(onPressed: press, icon: icon, label: label)
        : FilledButton.icon(onPressed: press, icon: icon, label: label);
  }

  Future<void> _press(BuildContext context) async {
    final b = on.length == 1 ? on.first : await pick?.call(context);
    if (b == null || !context.mounted) return;
    await runAgents(context, b.$1, b.$2, run: !running);
  }
}

/// "PC settings: Dark factory, 2 workers, 2 reviewers"
String setupText(BuildContext context, AgentSetup s) {
  final l = context.interfaceLanguage;
  return [
    '${l.text('Setelan PC', 'PC settings')}: ${switch (s.mode) {
      'semi' => l.text('Semi-otomatis', 'Semi-automatic'),
      'dark' => 'Dark factory',
      _ => 'Manual',
    }}',
    '${s.workers} ${l.text('worker', s.workers == 1 ? 'worker' : 'workers')}',
    if (s.reviewers > 0)
      '${s.reviewers} ${l.text('reviewer', s.reviewers == 1 ? 'reviewer' : 'reviewers')}',
  ].join(', ');
}
