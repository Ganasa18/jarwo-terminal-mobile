import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';

/// Something in Pipeline that waits for the owner: an interview question
/// or a tied review. Shown as a notification while the app is away.
class PipelineAlert {
  const PipelineAlert(this.blueprint, this.title, this.text);

  final String blueprint, title, text;

  /// The notification tag; tapping it opens the blueprint.
  String get tag => '$pipelineTagPrefix$blueprint';
}

const pipelineTagPrefix = 'pipeline:';

/// The blueprint a notification tag opens, or null for a session's tag.
String? pipelineBlueprintOf(String tag) =>
    tag.startsWith(pipelineTagPrefix) && tag.length > pipelineTagPrefix.length
    ? tag.substring(pipelineTagPrefix.length)
    : null;

/// The PC names a question's blueprint by its folder (spec.rs `slug`).
String blueprintSlug(String name) =>
    name.trim().toLowerCase().split(RegExp(r'\s+')).join('-');

/// What changed since the list was last seen: each new question or tie
/// notifies once; a blueprint with nothing waiting any more is cleared.
class PipelineAlerts {
  Map<String, Set<String>>? _waiting;

  ({List<PipelineAlert> fresh, List<String> resolved}) update(
    List<BlueprintSummary> blueprints,
    List<InterviewQuestion> questions, {
    bool english = false,
  }) {
    String nameOf(String blueprint) =>
        blueprints
            .where(
              (b) => b.name == blueprint || blueprintSlug(b.name) == blueprint,
            )
            .firstOrNull
            ?.name ??
        blueprint;

    final waiting = <String, Set<String>>{};
    final alerts = <String, PipelineAlert>{};
    for (final q in questions) {
      final name = nameOf(q.blueprint);
      final key = 'q:${q.id}:${q.question}';
      (waiting[name] ??= {}).add(key);
      alerts[key] = PipelineAlert(
        name,
        'Interview · $name',
        q.question.isNotEmpty
            ? q.question
            : english
            ? 'An agent is waiting for your answer.'
            : 'Agen menunggu jawaban Anda.',
      );
    }
    for (final b in blueprints) {
      for (final stage in reviewStages) {
        if (b.status(stage) != 'seri') continue;
        final key = 'seri:${b.name}:$stage';
        (waiting[b.name] ??= {}).add(key);
        alerts[key] = PipelineAlert(
          b.name,
          'Review ${stage.toUpperCase()} · ${b.name}',
          english
              ? 'The vote is tied. Approve it or ask for a revision.'
              : 'Voting seri. Putuskan setuju atau revisi.',
        );
      }
    }
    final before = _waiting;
    _waiting = waiting;
    // The first list is what was already there when the app started.
    if (before == null) return (fresh: const [], resolved: const []);
    final seen = {for (final keys in before.values) ...keys};
    final fresh = [
      for (final MapEntry(:key, :value) in alerts.entries)
        if (!seen.contains(key)) value,
    ];
    final resolved = [
      for (final name in before.keys)
        if (!waiting.containsKey(name)) name,
    ];
    return (fresh: fresh, resolved: resolved);
  }
}
