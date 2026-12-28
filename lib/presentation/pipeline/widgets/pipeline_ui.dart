import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/components/badge/agent_badge.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_steps.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/agent_profile.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';
import 'package:jarwo_terminal_mobile/theme/app_colors.dart';

/// Shared pieces of the Pipeline screens: labels, colours, cards, the
/// bottom action bar, and the one way an action is sent and reported.

String stageLabel(BuildContext context, String stage) => switch (stage) {
  'prd' => 'PRD',
  'alur' => context.uiText('Alur', 'Flow'),
  'ui' => 'UI',
  'issues' => 'Issues',
  'interview' => 'Interview',
  _ => context.uiText('Tugas', 'Tasks'),
};

String stepTitle(BuildContext context, StepKey key) => switch (key) {
  StepKey.interview => context.uiText('Interview', 'Interview'),
  StepKey.prd => context.uiText('Review PRD', 'PRD review'),
  StepKey.alur => context.uiText('Review alur', 'Flow review'),
  StepKey.ui => context.uiText('Review UI', 'UI review'),
  StepKey.issues => 'Issue Generator',
  StepKey.tasks => context.uiText(
    'Tugas & Orchestrator',
    'Tasks & orchestrator',
  ),
};

String reviewStatusLabel(BuildContext context, String status) =>
    switch (status) {
      'berjalan' => context.uiText('Voting berjalan', 'Voting'),
      'disetujui' => context.uiText('Disetujui', 'Approved'),
      'revisi' => context.uiText('Perlu revisi', 'Needs revision'),
      'ditolak' => context.uiText('Ditolak', 'Rejected'),
      'seri' => context.uiText('Seri · keputusanmu', 'Tie · your call'),
      'dilewati' => context.uiText('Dilewati', 'Skipped'),
      _ => context.uiText('Belum dimulai', 'Not started'),
    };

String cardStatusLabel(BuildContext context, String status) => switch (status) {
  'dikerjakan' => context.uiText('Dikerjakan', 'In progress'),
  'review' => 'Review',
  'qa' => 'QA',
  'terblokir' => context.uiText('Terblokir', 'Blocked'),
  'selesai' => context.uiText('Selesai', 'Done'),
  _ => 'Backlog',
};

String verdictLabel(BuildContext context, String verdict) => switch (verdict) {
  'setuju' => context.uiText('Setuju', 'Approve'),
  'revisi' => context.uiText('Revisi', 'Revise'),
  'tolak' => context.uiText('Tolak', 'Reject'),
  _ => verdict,
};

Color verdictColor(BuildContext context, String verdict) => switch (verdict) {
  'setuju' => AppColors.done,
  'revisi' => AppColors.ask,
  _ => Theme.of(context).colorScheme.error,
};

Color stepColor(BuildContext context, StepStatus state) => switch (state) {
  StepStatus.done => AppColors.done,
  StepStatus.owner => AppColors.ask,
  StepStatus.working => AppColors.busy,
  StepStatus.open => AppColors.accent,
  StepStatus.locked => Theme.of(context).colorScheme.onSurfaceVariant,
};

Color reviewColor(BuildContext context, String status) => switch (status) {
  'disetujui' || 'dilewati' => AppColors.done,
  'seri' || 'revisi' => AppColors.ask,
  'ditolak' => Theme.of(context).colorScheme.error,
  'berjalan' => AppColors.busy,
  _ => Theme.of(context).colorScheme.onSurfaceVariant,
};

Color cardColor(BuildContext context, String status) => switch (status) {
  'dikerjakan' => AppColors.busy,
  'review' => AppColors.ask,
  'qa' => AppColors.qa,
  'terblokir' => Theme.of(context).colorScheme.error,
  'selesai' => AppColors.done,
  _ => Theme.of(context).colorScheme.onSurfaceVariant,
};

String agoText(BuildContext context, int ms) {
  if (ms <= 0) return '';
  final minutes = (DateTime.now().millisecondsSinceEpoch - ms) ~/ 60000;
  if (minutes < 1) return context.uiText('baru saja', 'just now');
  if (minutes < 60) {
    return context.uiText('$minutes mnt lalu', '${minutes}m ago');
  }
  final hours = minutes ~/ 60;
  if (hours < 24) return context.uiText('$hours j lalu', '${hours}h ago');
  return context.uiText('${hours ~/ 24} hr lalu', '${hours ~/ 24}d ago');
}

/// The card look of the app: surface, hairline, radius 18.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.onTap,
    this.accent,
    this.padding = const EdgeInsets.all(16),
  });
  final Widget child;
  final VoidCallback? onTap;

  /// A coloured edge for the one card that needs the owner.
  final Color? accent;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(
          color: accent ?? scheme.outlineVariant,
          width: accent == null ? 1 : 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  const Pill(this.label, this.color, {super.key, this.icon});
  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .14),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 12, color: _ink(context, color)),
          const SizedBox(width: 4),
        ],
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: _ink(context, color),
          ),
        ),
      ],
    ),
  );

  /// Status colours are pale: darken them on a light background to read.
  static Color _ink(BuildContext context, Color color) =>
      Theme.of(context).brightness == Brightness.dark
      ? color
      : Color.lerp(color, Colors.black, .45)!;
}

/// The number of a step in a circle, coloured by its state.
class StepBadge extends StatelessWidget {
  const StepBadge(this.number, this.state, {super.key});
  final int number;
  final StepStatus state;

  @override
  Widget build(BuildContext context) {
    final color = stepColor(context, state);
    final filled = state == StepStatus.done || state == StepStatus.owner;
    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? color : Colors.transparent,
        border: Border.all(color: color, width: 1.5),
      ),
      child: switch (state) {
        StepStatus.done => const Icon(
          Icons.check,
          size: 16,
          color: Color(0xff121820),
        ),
        StepStatus.locked => Icon(Icons.lock_outline, size: 14, color: color),
        _ => Text(
          '$number',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: filled ? const Color(0xff121820) : color,
          ),
        ),
      },
    );
  }
}

/// PRD · Alur · UI · Issues as four short bars, for the blueprint list.
class GateStrip extends StatelessWidget {
  const GateStrip(this.blueprint, {super.key});
  final BlueprintSummary blueprint;

  @override
  Widget build(BuildContext context) {
    final issues = blueprint.cardsTotal > 0
        ? (blueprint.finished ? 'disetujui' : 'berjalan')
        : '';
    final parts = [
      for (final s in reviewStages)
        (stageLabel(context, s), blueprint.status(s)),
      ('Issues', issues),
    ];
    return Row(
      children: [
        for (final (i, (label, status)) in parts.indexed) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: status.isEmpty || status == 'belum'
                        ? Theme.of(context).colorScheme.outlineVariant
                        : reviewColor(context, status),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

/// The main action stuck to the bottom of a phone screen.
class StickyBar extends StatelessWidget {
  const StickyBar({super.key, required this.children, this.note});
  final List<Widget> children;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Container(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: scheme.outlineVariant)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (note != null) ...[
                Text(
                  note!,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              for (final (i, child) in children.indexed) ...[
                if (i > 0) const SizedBox(height: 8),
                child,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class BusyLabel extends StatelessWidget {
  const BusyLabel(this.label, {super.key, required this.busy});
  final String label;
  final bool busy;

  @override
  Widget build(BuildContext context) => busy
      ? const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
      : Text(label);
}

/// What the owner sees above a Pipeline screen: offline with cached data,
/// a PC without Pipeline support, demo data, results not yet known.
class PipelineNotices extends StatelessWidget {
  const PipelineNotices({super.key, this.blueprint});

  /// Only this blueprint's uncertain actions; null shows all of them.
  final String? blueprint;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PipelineCubit>().state;
    final terminal = context.watch<TerminalCubit>().state;
    final uncertain = state.uncertain
        .where((u) => blueprint == null || u.blueprint == blueprint)
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (state.demo)
          _Notice(
            icon: Icons.science_outlined,
            color: AppColors.busy,
            text: context.uiText(
              'Data demo. Tindakan tidak dikirim ke PC.',
              'Demo data. Nothing is sent to your PC.',
            ),
          )
        else if (!state.online)
          _Notice(
            icon: Icons.cloud_off_outlined,
            color: AppColors.ask,
            text: terminal.phase == ConnectionPhase.unpaired
                ? context.uiText(
                    'Belum dipasangkan dengan PC.',
                    'Not paired with a PC yet.',
                  )
                : context.uiText(
                    'PC terputus. Data terakhir tetap tampil; tindakan '
                        'dinonaktifkan sampai tersambung lagi.',
                    'PC disconnected. Last data stays visible; actions are '
                        'off until it reconnects.',
                  ),
            action: terminal.phase == ConnectionPhase.unpaired
                ? null
                : (
                    context.uiText('Sambungkan ulang', 'Reconnect'),
                    () => context.read<TerminalCubit>().retryNow(),
                  ),
          )
        else if (!state.can(PipelineCaps.read))
          _Notice(
            icon: Icons.update,
            color: AppColors.ask,
            text: context.uiText(
              'Jarwo Terminal di PC belum mendukung Pipeline dari HP. '
                  'Perbarui aplikasi di PC.',
              'Jarwo Terminal on your PC does not support Pipeline from the '
                  'phone yet. Update the PC app.',
            ),
          ),
        for (final u in uncertain)
          _Notice(
            icon: Icons.help_outline,
            color: AppColors.ask,
            text: context.uiText(
              'Hasil belum diketahui: ${u.label}. Jangan kirim ulang; HP '
                  'menanyakan PC saat tersambung.',
              'Result unknown: ${u.label}. Do not send it again; the phone '
                  'asks the PC when it reconnects.',
            ),
            action: (
              context.uiText('Sudah dicek', 'Checked'),
              () async =>
                  context.read<PipelineCubit>().dismissUncertain(u.operationId),
            ),
          ),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.color,
    required this.text,
    this.action,
  });
  final IconData icon;
  final Color color;
  final String text;
  final (String, Future<void> Function())? action;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
    padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: color.withValues(alpha: .5)),
    ),
    child: Row(
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 10),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 12.5))),
        if (action != null)
          TextButton(onPressed: action!.$2, child: Text(action!.$1)),
      ],
    ),
  );
}

/// Sends one action and tells the owner how it ended. Never resends.
Future<bool> runPipelineAction(
  BuildContext context,
  String capability,
  PipelineAction action, {
  required String label,
  String? success,
}) async {
  final outcome = await context.read<PipelineCubit>().act(
    capability,
    action,
    label: label,
  );
  if (!context.mounted) return outcome.ok;
  final text = switch (outcome.kind) {
    OutcomeKind.done =>
      success ?? context.uiText('$label: terkirim.', '$label: sent.'),
    OutcomeKind.failed => outcome.message,
    OutcomeKind.unknown => context.uiText(
      'Hasil belum diketahui. Jangan kirim ulang; HP akan menanyakan PC.',
      'Result unknown. Do not resend; the phone will ask the PC.',
    ),
  };
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
  return outcome.ok;
}

/// Agents that can run on the PC (`agents` frame).
List<AgentProfile> usableAgents(TerminalState state) =>
    state.agents.where((a) => a.enabled && a.found).toList();

/// Choose agents as chips; [max] 1 makes it a single choice.
class AgentChips extends StatelessWidget {
  const AgentChips({
    super.key,
    required this.selected,
    required this.onChanged,
    this.max = 1,
  });
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;
  final int max;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<TerminalCubit>().state;
    final demo = context.read<PipelineCubit>().state.demo;
    final agents = usableAgents(state);
    final ids = agents.isEmpty && demo
        ? const ['claude', 'codex', 'gemini']
        : [for (final a in agents) a.id];
    if (ids.isEmpty) {
      return Text(
        context.uiText(
          'Tidak ada agen yang siap di PC.',
          'No agent is ready on the PC.',
        ),
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final id in ids)
          FilterChip(
            avatar: AgentBadge(profile: state.agent(id), id: id, size: 20),
            label: Text(state.agent(id)?.name ?? id),
            showCheckmark: max > 1,
            selected: selected.contains(id),
            onSelected: (on) {
              if (max == 1) return onChanged(on ? [id] : const []);
              final next = [...selected];
              on ? next.add(id) : next.remove(id);
              if (next.length <= max) onChanged(next);
            },
          ),
      ],
    );
  }
}

/// Title above a group of fields or cards.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.hint});
  final String text;
  final String? hint;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
        if (hint != null)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(
              hint!,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    ),
  );
}
