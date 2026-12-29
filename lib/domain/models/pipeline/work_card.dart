import 'package:jarwo_terminal_mobile/core/utils/json.dart';

/// One line of a task's story: who did what, and why it came back. The PC
/// sends kinds, so the phone tells it in the language of its own setting.
class WorkStep {
  WorkStep.fromJson(Json j)
    : who = text(j, 'who'),
      what = text(j, 'what'),
      note = text(j, 'text'),
      at = number(j, 'at');

  /// worker · reviewer · qa · owner · jarwo
  final String who;

  /// done · agreed · passed · approved · changes · blocked · conflict ·
  /// tests_failed · moved
  final String what;

  /// What was made, what has to change, or the status it was moved to.
  final String note;
  final int at;
}

/// A task as the PC lists it with its blueprint (`work_inbox_v1`), so the
/// inbox and the lanes need no blueprint opened.
class WorkCard {
  WorkCard.fromJson(Json j)
    : id = text(j, 'id'),
      title = text(j, 'title'),
      status = text(j, 'status', 'backlog'),
      priority = text(j, 'priority', 'P2'),
      updated = number(j, 'updated'),
      session = text(j, 'session'),
      reviewer = text(j, 'reviewer'),
      tester = text(j, 'tester'),
      aiWaiting = j['ai_waiting'] == true,
      revisions = number(j, 'revisions'),
      qaFails = number(j, 'qa_fails'),
      recordings = _texts(j['recordings']),
      result = text(j, 'result').trim(),
      decidedWith = text(j, 'with'),
      after = _texts(j['after']),
      unlocks = _texts(j['unlocks']),
      steps = List.unmodifiable(objects(j['steps']).map(WorkStep.fromJson));

  final String id, title, status, priority, session, reviewer, tester, result;
  final int updated, revisions, qaFails;
  final bool aiWaiting;
  final List<String> recordings;

  /// The last task of the chain this one is reviewed with; empty when it is
  /// decided on its own.
  final String decidedWith;

  /// Titles: what has to be done first, and what waits for this one.
  final List<String> after, unlocks;
  final List<WorkStep> steps;

  bool get blocked => status == 'terblokir';

  /// In review with nobody checking it: the owner decides.
  bool get toApprove =>
      status == 'review' &&
      reviewer.isEmpty &&
      !aiWaiting &&
      decidedWith.isEmpty;

  bool get forOwner => blocked || toApprove;
  bool get tested => status == 'qa' || qaFails > 0 || recordings.isNotEmpty;

  /// The step in progress answers a request for changes.
  WorkStep? get returned {
    final last = steps.lastOrNull;
    return last != null &&
            const ['changes', 'conflict', 'tests_failed'].contains(last.what)
        ? last
        : null;
  }

  /// The worker's step [i] answers a request for changes.
  bool isRevision(int i) =>
      steps[i].who == 'worker' &&
      steps[i].what == 'done' &&
      steps
          .take(i)
          .any(
            (s) =>
                const ['changes', 'conflict', 'tests_failed'].contains(s.what),
          );

  bool uses(String id) =>
      id.isNotEmpty && (session == id || reviewer == id || tester == id);
}

List<String> _texts(Object? value) => value is List
    ? List.unmodifiable(value.whereType<String>().where((s) => s.isNotEmpty))
    : const [];
