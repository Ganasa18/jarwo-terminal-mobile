import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';

/// The six steps of a blueprint as the owner walks them on the phone:
/// interview (spec.rs), the three review gates, issues, then the Kanban.
enum StepKey { interview, prd, alur, ui, issues, tasks }

enum StepStatus {
  /// Finished or approved.
  done,

  /// Waiting for the owner: a question, a tie, or a decision.
  owner,

  /// An agent or reviewer is working.
  working,

  /// Can be started by the owner now.
  open,

  /// A gate before it is not passed yet.
  locked,
}

class PipelineStep {
  const PipelineStep(this.key, this.state, {this.reason = ''});
  final StepKey key;
  final StepStatus state;

  /// The PC's own words for a locked gate.
  final String reason;

  String get stage => key.name;
}

List<PipelineStep> pipelineSteps(BlueprintSpec? spec, PipelineSnapshot? p) {
  final interview = spec == null
      ? StepStatus.open
      : spec.question != null
      ? StepStatus.owner
      : spec.written
      ? StepStatus.done
      : StepStatus.working;
  PipelineStep review(StepKey key) {
    if (p == null) return PipelineStep(key, StepStatus.locked);
    final gate = p.gate(key.name);
    if (gate.isNotEmpty) {
      return PipelineStep(key, StepStatus.locked, reason: gate);
    }
    final r = p.review(key.name);
    return PipelineStep(key, switch (r.status) {
      'disetujui' || 'dilewati' => StepStatus.done,
      'seri' => StepStatus.owner,
      'berjalan' =>
        r.ai && r.aiVotes.length < r.reviewers.length
            ? StepStatus.working
            : StepStatus.owner,
      // A decision to revise waits for the owner to send it to an agent.
      'revisi' || 'ditolak' =>
        r.revisionSentTo.isNotEmpty ? StepStatus.working : StepStatus.owner,
      _ => StepStatus.open,
    });
  }

  final issues = p == null
      ? const PipelineStep(StepKey.issues, StepStatus.locked)
      : p.gate('issues').isNotEmpty
      ? PipelineStep(
          StepKey.issues,
          StepStatus.locked,
          reason: p.gate('issues'),
        )
      : p.cards.isNotEmpty
      ? const PipelineStep(StepKey.issues, StepStatus.done)
      : p.issueRunning
      ? const PipelineStep(StepKey.issues, StepStatus.working)
      : const PipelineStep(StepKey.issues, StepStatus.open);
  final tasks = p == null || p.cards.isEmpty
      ? const PipelineStep(StepKey.tasks, StepStatus.locked)
      : p.cards.every((c) => c.status == 'selesai')
      ? const PipelineStep(StepKey.tasks, StepStatus.done)
      : p.orchestrator.running || p.count('dikerjakan') > 0
      ? const PipelineStep(StepKey.tasks, StepStatus.working)
      : p.count('terblokir') > 0 || p.count('review') > 0
      ? const PipelineStep(StepKey.tasks, StepStatus.owner)
      : const PipelineStep(StepKey.tasks, StepStatus.open);
  return [
    PipelineStep(StepKey.interview, interview),
    review(StepKey.prd),
    review(StepKey.alur),
    review(StepKey.ui),
    issues,
    tasks,
  ];
}

/// The step the owner should look at first: theirs, else the first open one.
PipelineStep? focusStep(List<PipelineStep> steps) =>
    steps.where((s) => s.state == StepStatus.owner).firstOrNull ??
    steps.where((s) => s.state == StepStatus.open).firstOrNull;
