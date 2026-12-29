import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_card.dart';

/// Pipeline data as Jarwo Terminal on the PC reports it (`pipeline::open`
/// and `spec::open` in apps/jarwo-terminal). The PC owns every rule; these
/// types only read what it sends and explain it to the owner.

List<String> strings(Object? value) => value is List
    ? value
          .whereType<String>()
          .map((s) => s.trim())
          .where((s) => s.isNotEmpty)
          .toList(growable: false)
    : const [];

const reviewStages = ['prd', 'alur', 'ui'];
const cardStatuses = [
  'backlog',
  'dikerjakan',
  'review',
  'terblokir',
  'selesai',
];
const cardPriorities = ['P0', 'P1', 'P2', 'P3'];
const verdicts = ['setuju', 'revisi', 'tolak'];
const owner = 'pemilik';
const maxCards = 80, maxParallel = 4, minReviewers = 2, maxReviewers = 5;

class PipelineVote {
  PipelineVote.fromJson(Json j)
    : reviewer = text(j, 'reviewer'),
      agent = text(j, 'agent'),
      verdict = text(j, 'verdict'),
      notes = text(j, 'notes'),
      findings = strings(j['findings']),
      at = number(j, 'at');
  final String reviewer, agent, verdict, notes;
  final List<String> findings;
  final int at;

  bool get byOwner => reviewer == owner;
  bool get asksChange =>
      (verdict == 'revisi' || verdict == 'tolak') &&
      (notes.trim().isNotEmpty || findings.isNotEmpty);
}

class PipelineRound {
  PipelineRound.fromJson(Json j)
    : round = number(j, 'round'),
      mode = text(j, 'mode'),
      status = text(j, 'status'),
      votes = objects(j['votes']).map(PipelineVote.fromJson).toList(),
      at = number(j, 'at');
  final int round, at;
  final String mode, status;
  final List<PipelineVote> votes;
}

class PipelineReview {
  PipelineReview.fromJson(Json j)
    : mode = text(j, 'mode'),
      reviewers = strings(j['reviewers']),
      round = number(j, 'round'),
      votes = objects(j['votes']).map(PipelineVote.fromJson).toList(),
      status = text(j, 'status'),
      target = text(j, 'target'),
      platform = text(j, 'platform'),
      revisionSentTo = text(j, 'revision_sent_to'),
      revisionSentAt = number(j, 'revision_sent_at'),
      token = text(j, 'token'),
      history = objects(j['history']).map(PipelineRound.fromJson).toList();
  final String mode, status, target, platform, revisionSentTo, token;
  final List<String> reviewers;
  final int round, revisionSentAt;
  final List<PipelineVote> votes;
  final List<PipelineRound> history;

  /// Only each reviewer's last vote counts (pipeline.rs `last_votes`).
  List<PipelineVote> get lastVotes {
    final seen = <String>{};
    return votes.reversed
        .where((v) => seen.add(v.reviewer))
        .toList()
        .reversed
        .toList();
  }

  List<PipelineVote> get aiVotes => lastVotes.where((v) => !v.byOwner).toList();
  PipelineVote? get ownerVote => lastVotes.where((v) => v.byOwner).lastOrNull;
  bool get approved => status == 'disetujui' || status == 'dilewati';
  bool get running => status == 'berjalan';
  bool get tie => status == 'seri';
  bool get ai => mode == 'ai';

  /// The PC refuses `revise` without notes unless a vote asked for changes.
  bool get hasRevisionNotes => lastVotes.any((v) => v.asksChange);
}

class PipelineCard {
  PipelineCard.fromJson(Json j)
    : id = text(j, 'id'),
      title = text(j, 'title'),
      body = text(j, 'body'),
      criteria = strings(j['criteria']),
      priority = text(j, 'priority', 'P2'),
      deps = strings(j['deps']),
      chain = strings(j['chain']),
      labels = strings(j['labels']),
      estimate = text(j, 'estimate'),
      status = text(j, 'status', 'backlog'),
      session = text(j, 'session'),
      notes = strings(j['notes']),
      updated = number(j, 'updated'),
      reviewer = text(j, 'reviewer'),
      aiWaiting = j['ai_waiting'] == true,
      findings = text(j, 'findings'),
      tester = text(j, 'tester'),
      qaWhy = text(j, 'qa_why'),
      revisions = number(j, 'revisions'),
      retries = number(j, 'retries'),
      qaFails = number(j, 'qa_fails'),
      holdUntil = number(j, 'hold_until'),
      recordings = strings(j['recordings']);
  final String id, title, body, priority, estimate, status, session;
  final List<String> criteria, deps, labels, notes;

  /// Cards done just before it in the same session: decided together with it.
  final List<String> chain;
  final int updated;

  /// The AI reviewer session and its last findings (empty when none).
  final String reviewer, findings;

  /// The QA session testing it in a VM; empty while it waits in the queue.
  final String tester, qaWhy;
  final int revisions, retries, qaFails, holdUntil;
  bool get hasQaEvidence => inQa || qaFails > 0 || recordings.isNotEmpty;

  /// QA recordings on the PC, relative to the workspace.
  final List<String> recordings;

  bool get inQa => status == 'qa';

  /// QA sent it back at least once, and it is not done yet.
  bool get qaFailed => qaFails > 0 && status != 'selesai';

  /// In review with nobody checking it: the owner is to look at it.
  bool get forOwner => status == 'review' && reviewer.isEmpty && !aiWaiting;

  /// Waits for a free AI reviewer.
  final bool aiWaiting;

  /// An agent is working on it: the PC refuses manual moves.
  bool get locked => status == 'dikerjakan' && session.isNotEmpty;
}

class Orchestrator {
  Orchestrator.fromJson(Json j)
    : running = j['running'] == true,
      agent = text(j, 'agent'),
      parallel = number(j, 'parallel'),
      log = strings(j['log']);
  final bool running;
  final String agent;
  final int parallel;
  final List<String> log;
}

class AgentSettings {
  const AgentSettings({
    this.reviewers = const {},
    this.generator = '',
    this.worker = '',
    this.parallel = 1,
  });

  factory AgentSettings.fromJson(Json j) => AgentSettings(
    reviewers: {
      for (final stage in reviewStages)
        if (j['reviewers'] is Json)
          stage: strings((j['reviewers'] as Json)[stage]),
    },
    generator: text(j, 'generator'),
    worker: text(j, 'worker'),
    parallel: number(j, 'parallel').clamp(1, maxParallel),
  );

  final Map<String, List<String>> reviewers;
  final String generator, worker;
  final int parallel;

  List<String> reviewersFor(String stage) => reviewers[stage] ?? const [];

  AgentSettings copy({
    Map<String, List<String>>? reviewers,
    String? generator,
    String? worker,
    int? parallel,
  }) => AgentSettings(
    reviewers: reviewers ?? this.reviewers,
    generator: generator ?? this.generator,
    worker: worker ?? this.worker,
    parallel: parallel ?? this.parallel,
  );

  Json toJson() => {
    'reviewers': reviewers,
    'generator': generator,
    'worker': worker,
    'parallel': parallel,
  };

  /// The same check the PC makes (`settings_save`).
  String? get problem {
    for (final list in reviewers.values) {
      if (list.isNotEmpty &&
          (list.length < minReviewers || list.length > maxReviewers)) {
        return 'Setiap voting memerlukan 2–5 reviewer.';
      }
    }
    return null;
  }

  @override
  bool operator ==(Object other) =>
      other is AgentSettings &&
      other.generator == generator &&
      other.worker == worker &&
      other.parallel == parallel &&
      reviewStages.every(
        (s) => reviewersFor(s).join(',') == other.reviewersFor(s).join(','),
      );

  @override
  int get hashCode => Object.hash(generator, worker, parallel);
}

class UserFlow {
  UserFlow.fromJson(Json j)
    : code = text(j, 'code'),
      name = text(j, 'name'),
      steps = number(j, 'steps');
  final String code, name;
  final int steps;
}

/// `pipeline::open` plus the revision the PC stamps on each change.
class PipelineSnapshot {
  PipelineSnapshot.fromJson(Json j)
    : name = text(_pipeline(j), 'name'),
      revision = number(j, 'revision'),
      prd = PipelineReview.fromJson(_part(_pipeline(j), 'prd')),
      alur = PipelineReview.fromJson(_part(_pipeline(j), 'alur')),
      ui = PipelineReview.fromJson(_part(_pipeline(j), 'ui')),
      issueSession = text(_pipeline(j), 'issue_session'),
      cards = objects(
        _pipeline(j)['cards'],
      ).map(PipelineCard.fromJson).toList(),
      orchestrator = Orchestrator.fromJson(_part(_pipeline(j), 'orch')),
      settings = AgentSettings.fromJson(_part(_pipeline(j), 'settings')),
      gates = {
        for (final stage in [...reviewStages, 'issues'])
          stage: j['gates'] is Json
              ? text(j['gates'] as Json, stage).trim()
              : '',
      },
      ready = strings(j['ready']),
      diagrams = strings(j['diagrams']),
      design = text(j, 'design'),
      platform = text(j, 'platform'),
      designs = strings(j['designs']),
      designReady = j['design_ready'] == true,
      flows = objects(j['flows']).map(UserFlow.fromJson).toList(),
      issueRunning = j['issue_running'] == true,
      _spent = {
        for (final m in objects(j['issue_metrics']))
          if (m['stage_ms'] is Json) text(m, 'issue_id'): m['stage_ms'] as Json,
      };

  static Json _pipeline(Json j) =>
      j['pipeline'] is Json ? j['pipeline'] as Json : const {};
  static Json _part(Json j, String key) =>
      j[key] is Json ? j[key] as Json : const {};

  final String name, issueSession, design, platform;
  final int revision;
  final PipelineReview prd, alur, ui;
  final List<PipelineCard> cards;
  final Orchestrator orchestrator;
  final AgentSettings settings;

  /// Why a stage cannot start yet; empty when it is open.
  final Map<String, String> gates;
  final List<String> ready, diagrams, designs;
  final bool designReady, issueRunning;
  final List<UserFlow> flows;
  final Map<String, Json> _spent;

  /// Milliseconds agents worked on [card] as `worker`, `review` or `qa`.
  int spent(String card, String role) => number(_spent[card] ?? const {}, role);

  PipelineReview review(String stage) => switch (stage) {
    'prd' => prd,
    'alur' => alur,
    _ => ui,
  };

  String gate(String stage) => gates[stage] ?? '';

  PipelineCard? card(String id) => cards.where((c) => c.id == id).firstOrNull;

  int count(String status) => cards.where((c) => c.status == status).length;

  /// The review the owner has to settle first, if any.
  String? get waitingStage {
    for (final stage in reviewStages) {
      final r = review(stage);
      if (gate(stage).isEmpty && r.tie) return stage;
    }
    return null;
  }

  /// Why the owner cannot move [card] to [status], or null when the PC
  /// would accept it (pipeline.rs `card_move`). Only a hint: the PC decides.
  String? moveBlock(PipelineCard card, String status) {
    if (card.status == status) return 'Sudah di status ini.';
    if (card.locked) return 'Dikunci selama dikerjakan agen.';
    if (status == 'dikerjakan' || status == 'selesai') {
      final open = card.deps
          .where((d) => !card.chain.contains(d))
          .where((d) => this.card(d)?.status != 'selesai')
          .toList();
      if (open.isNotEmpty) return '${open.join(', ')} belum selesai.';
    }
    if (card.status == 'selesai' &&
        cards.any((c) => c.deps.contains(card.id) && c.status != 'backlog')) {
      return 'Tugas lain sudah memakai hasilnya.';
    }
    return null;
  }
}

class InterviewOption {
  InterviewOption.fromJson(Json j)
    : text = _text(j, 'teks'),
      note = _text(j, 'keterangan'),
      recommended = j['disarankan'] == true;
  static String _text(Json j, String key) =>
      j[key] is String ? j[key] as String : '';
  final String text, note;
  final bool recommended;
}

/// A `tanya_pengguna` question an agent is waiting on (spec.rs).
class InterviewQuestion {
  InterviewQuestion.fromJson(Json j)
    : id = number(j, 'id'),
      root = text(j, 'root'),
      blueprint = text(j, 'name', text(j, 'blueprint')),
      session = text(j, 'session'),
      question = text(j, 'question'),
      topic = text(j, 'topic'),
      options = objects(j['options']).map(InterviewOption.fromJson).toList(),
      order = number(j, 'number'),
      total = number(j, 'total'),
      at = number(j, 'at');
  final int id, order, total, at;
  final String root, blueprint, session, question, topic;
  final List<InterviewOption> options;

  /// The answer the desktop sends for "Lewati".
  static const skip =
      'Lewati — pakai pilihan yang disarankan dan catat sebagai asumsi.';

  /// The agent stops waiting after 30 minutes (spec.rs ASK_BUDGET).
  int remainingMinutes(int nowMs) =>
      at <= 0 ? 30 : (30 - (nowMs - at) ~/ 60000).clamp(0, 30);
}

class InterviewAnswer {
  InterviewAnswer.fromJson(Json j)
    : question = text(j, 'question'),
      answer = text(j, 'answer'),
      at = number(j, 'at');
  final String question, answer;
  final int at;
}

class BlueprintFile {
  BlueprintFile.fromJson(Json j)
    : file = text(j, 'file'),
      bytes = number(j, 'bytes'),
      modifiedMs = number(j, 'modified_ms');
  final String file;
  final int bytes, modifiedMs;
}

/// `spec::open`: the interview behind a blueprint.
class BlueprintSpec {
  BlueprintSpec.fromJson(Json j)
    : name = text(_state(j), 'name'),
      platform = text(_state(j), 'platform'),
      description = text(_state(j), 'description'),
      stage = text(_state(j), 'stage'),
      features = strings(_state(j)['features']),
      answers = objects(
        _state(j)['answers'],
      ).map(InterviewAnswer.fromJson).toList(),
      session = text(_state(j), 'session'),
      files = objects(j['files']).map(BlueprintFile.fromJson).toList(),
      question = j['question'] is Json
          ? InterviewQuestion.fromJson(j['question'] as Json)
          : null;
  static Json _state(Json j) =>
      j['state'] is Json ? j['state'] as Json : const {};

  /// [spec] with a question the blueprint list already reported.
  BlueprintSpec.withQuestion(
    BlueprintSpec spec,
    InterviewQuestion this.question,
  ) : name = spec.name,
      platform = spec.platform,
      description = spec.description,
      stage = spec.stage,
      features = spec.features,
      answers = spec.answers,
      session = spec.session,
      files = spec.files;

  final String name, platform, description, stage, session;
  final List<String> features;
  final List<InterviewAnswer> answers;
  final List<BlueprintFile> files;
  final InterviewQuestion? question;

  bool get written => stage == 'selesai';
}

/// One row of `pipeline_list`: enough to list and rank blueprints.
class BlueprintSummary {
  BlueprintSummary.fromJson(Json j)
    : name = text(j, 'name'),
      stage = text(j, 'stage'),
      platform = text(j, 'platform'),
      docs = number(j, 'docs'),
      updatedMs = number(j, 'updated_ms'),
      prd = text(_p(j), 'prd'),
      alur = text(_p(j), 'alur'),
      ui = text(_p(j), 'ui'),
      cardsTotal = number(_p(j), 'cards_total'),
      cardsDone = number(_p(j), 'cards_done'),
      cardsBlocked = number(_p(j), 'cards_blocked'),
      cardsActive = number(_p(j), 'cards_active'),
      votesIn = number(_p(j), 'votes_in'),
      reviewers = number(_p(j), 'reviewers'),
      running = _p(j)['orchestrator_running'] == true,
      issueRunning = _p(j)['issue_running'] == true,
      question = j['question'] == true,
      cards = _p(j)['cards'] is List
          ? List.unmodifiable(objects(_p(j)['cards']).map(WorkCard.fromJson))
          : null;
  static Json _p(Json j) =>
      j['pipeline'] is Json ? j['pipeline'] as Json : const {};

  final String name, stage, platform, prd, alur, ui;
  final int docs, updatedMs, cardsTotal, cardsDone, cardsBlocked, cardsActive;
  final int votesIn, reviewers;
  final bool running, issueRunning, question;

  /// Every task with its story; null from a PC without `work_inbox_v1`.
  final List<WorkCard>? cards;

  String status(String stage) => switch (stage) {
    'prd' => prd,
    'alur' => alur,
    _ => ui,
  };

  /// The owner must act: an interview question or a tied review.
  bool get needsOwner =>
      question || reviewStages.any((s) => status(s) == 'seri');
  bool get active =>
      running ||
      issueRunning ||
      cardsActive > 0 ||
      reviewStages.any((s) => status(s) == 'berjalan');
  bool get finished => cardsTotal > 0 && cardsDone == cardsTotal;
}
