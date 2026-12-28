import 'dart:async';
import 'dart:typed_data';

import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/flow_diagram.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_opened.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_steps.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/ui_manifest.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/saved_pc.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/pipeline/pipeline_repository.dart';
import 'package:jarwo_terminal_mobile/infrastructure/repositories/pipeline/demo_pipeline_repository.dart';
import 'package:test/test.dart';

class _NoCredentials implements CredentialRepository {
  @override
  Future<SavedPc?> read() async => null;
  @override
  Future<void> save(SavedPc value) async {}
  @override
  Future<void> clear() async {}
}

Json _review(
  String status, {
  List<Json> votes = const [],
  List<String> reviewers = const [],
  String mode = 'ai',
}) => {
  'mode': mode,
  'reviewers': reviewers,
  'round': 1,
  'votes': votes,
  'status': status,
  'revision_sent_to': '',
  'history': <Json>[],
};

Json _vote(
  String reviewer,
  String verdict, {
  String notes = '',
  List<String> findings = const [],
}) => {
  'reviewer': reviewer,
  'agent': 'codex',
  'verdict': verdict,
  'notes': notes,
  'findings': findings,
  'at': 1,
};

Json _card(
  String id,
  String status, {
  List<String> deps = const [],
  String session = '',
}) => {
  'id': id,
  'title': id,
  'status': status,
  'deps': deps,
  'session': session,
  'priority': 'P2',
};

Json _opened({
  int revision = 1,
  Json? ui,
  List<Json> cards = const [],
  Map<String, String> gates = const {},
}) => {
  'revision': revision,
  'pipeline': {
    'name': 'demo',
    'prd': _review('disetujui'),
    'alur': _review('disetujui'),
    'ui': ui ?? _review('belum', mode: ''),
    'cards': cards,
    'orch': {'running': false, 'parallel': 1, 'log': <String>[]},
    'settings': <String, Object>{},
  },
  'gates': {'prd': null, 'alur': null, 'ui': null, 'issues': null, ...gates},
};

/// Answers like a PC; counts every action it was sent.
class _FakeApi implements PipelineRepository {
  final sent = <String>[];
  ActionOutcome Function(PipelineAction action) reply = (_) =>
      const ActionOutcome(OutcomeKind.done);
  Completer<void>? hold;
  Json openFrame = _opened();

  @override
  bool get demo => true;
  @override
  Stream<Json> get events => const Stream.empty();
  @override
  Future<PipelineList> list(String root) async => const PipelineList([], []);
  @override
  Future<PipelineOpened> open(String root, String name) async =>
      PipelineOpened.fromJson(openFrame);
  @override
  Future<String> document(String root, String name, String file) async => '';
  @override
  Future<UiManifest> uiManifest(String root, String name) async =>
      UiManifest.fromJson(const {});
  @override
  Future<Uint8List?> image(String path) async => null;
  @override
  Future<FlowDiagram> diagram(String root, String name, String diagram) async =>
      FlowDiagram.fromJson(const {});
  @override
  Future<void> subscribe(String root, String name) async {}
  @override
  Future<void> unsubscribe(String root, String name) async {}
  @override
  Future<ActionOutcome> act(PipelineAction action, String operationId) async {
    sent.add(action.type);
    await hold?.future;
    return reply(action);
  }

  @override
  Future<ActionOutcome> status(String operationId) async =>
      const ActionOutcome(OutcomeKind.unknown);
}

void main() {
  group('domain', () {
    test('only the last vote of each reviewer counts', () {
      final r = PipelineReview.fromJson(
        _review(
          'seri',
          reviewers: ['a', 'b'],
          votes: [
            _vote('a', 'revisi'),
            _vote('b', 'setuju'),
            _vote('a', 'setuju'),
          ],
        ),
      );
      expect(r.lastVotes.map((v) => '${v.reviewer}:${v.verdict}'), [
        'b:setuju',
        'a:setuju',
      ]);
      expect(r.hasRevisionNotes, isFalse);
    });

    test('revision needs notes or a finding from a revise vote', () {
      final r = PipelineReview.fromJson(
        _review(
          'seri',
          votes: [
            _vote('a', 'revisi', findings: ['Tambah layar offline']),
          ],
        ),
      );
      expect(r.hasRevisionNotes, isTrue);
    });

    test('card moves follow the PC rules', () {
      final p = PipelineSnapshot.fromJson(
        _opened(
          cards: [
            _card('ISS-001', 'selesai'),
            _card('ISS-002', 'backlog', deps: ['ISS-003']),
            _card('ISS-003', 'dikerjakan', session: 's1'),
            _card('ISS-004', 'dikerjakan', deps: ['ISS-001']),
          ],
        ),
      );
      expect(p.moveBlock(p.card('ISS-003')!, 'backlog'), contains('Dikunci'));
      expect(
        p.moveBlock(p.card('ISS-002')!, 'dikerjakan'),
        contains('ISS-003'),
      );
      expect(p.moveBlock(p.card('ISS-002')!, 'terblokir'), isNull);
      expect(
        p.moveBlock(p.card('ISS-001')!, 'backlog'),
        contains('Tugas lain'),
      );
    });

    test('the last card of a chain can be approved for all of it', () {
      final last = _card('ISS-002', 'review', deps: ['ISS-001']);
      PipelineSnapshot board(Map<String, dynamic> card) =>
          PipelineSnapshot.fromJson(
            _opened(cards: [_card('ISS-001', 'review'), card]),
          );
      final alone = board(last);
      expect(
        alone.moveBlock(alone.card('ISS-002')!, 'selesai'),
        contains('ISS-001'),
      );
      final chain = board({
        ...last,
        'chain': ['ISS-001'],
      });
      expect(chain.moveBlock(chain.card('ISS-002')!, 'selesai'), isNull);
    });

    test('settings need 2–5 reviewers per vote', () {
      expect(
        const AgentSettings(
          reviewers: {
            'prd': ['codex'],
          },
        ).problem,
        isNotNull,
      );
      expect(
        const AgentSettings(
          reviewers: {
            'prd': ['codex', 'claude'],
          },
        ).problem,
        isNull,
      );
      expect(const AgentSettings(reviewers: {'prd': []}).problem, isNull);
    });
  });

  group('steps', () {
    test('a tie waits for the owner and later gates stay locked', () {
      final p = PipelineSnapshot.fromJson(
        _opened(
          ui: _review(
            'seri',
            reviewers: ['a', 'b'],
            votes: [_vote('a', 'setuju'), _vote('b', 'revisi')],
          ),
          gates: {'issues': 'Review UI belum disetujui.'},
        ),
      );
      final spec = BlueprintSpec.fromJson({
        'state': {'name': 'demo', 'stage': 'selesai'},
      });
      final steps = pipelineSteps(spec, p);
      expect(steps.map((s) => s.state), [
        StepStatus.done,
        StepStatus.done,
        StepStatus.done,
        StepStatus.owner,
        StepStatus.locked,
        StepStatus.locked,
      ]);
      expect(steps[4].reason, 'Review UI belum disetujui.');
      expect(focusStep(steps)?.key, StepKey.ui);
    });

    test('a revise decision not yet sent to an agent waits for the owner', () {
      final p = PipelineSnapshot.fromJson(_opened(ui: _review('revisi')));
      expect(pipelineSteps(null, p)[3].state, StepStatus.owner);
    });

    test('a waiting interview question comes first', () {
      final spec = BlueprintSpec.fromJson({
        'state': {'name': 'demo', 'stage': 'interview'},
        'question': {
          'id': 3,
          'question': 'Siapa penggunanya?',
          'options': <Json>[],
        },
      });
      expect(pipelineSteps(spec, null).first.state, StepStatus.owner);
    });
  });

  group('cubit', () {
    late TerminalCubit terminal;
    late _FakeApi api;
    late PipelineCubit cubit;
    const action = PipelineAction('pipeline_review_decide', {
      'name': 'demo',
    }, key: 'decide:ui');

    setUp(() {
      terminal = TerminalCubit(_NoCredentials());
      api = _FakeApi();
      cubit = PipelineCubit(api, terminal);
    });
    tearDown(() async {
      await cubit.close();
      await terminal.close();
    });

    test('an unknown result is listed and never sent again', () async {
      api.reply = (_) => const ActionOutcome(OutcomeKind.unknown);
      final outcome = await cubit.act(
        PipelineCaps.review,
        action,
        label: 'Setujui UI',
      );
      expect(outcome.kind, OutcomeKind.unknown);
      expect(api.sent, ['pipeline_review_decide']);
      expect(cubit.state.uncertain.single.label, 'Setujui UI');
      expect(cubit.state.busy, isEmpty);
    });

    test('a second tap while the first is on its way is refused', () async {
      api.hold = Completer<void>();
      final first = cubit.act(PipelineCaps.review, action, label: 'x');
      final second = await cubit.act(PipelineCaps.review, action, label: 'x');
      expect(second.kind, OutcomeKind.failed);
      api.hold!.complete();
      expect((await first).ok, isTrue);
      expect(api.sent, hasLength(1));
    });

    test('an older reply does not replace newer data', () async {
      api.openFrame = _opened(revision: 5);
      await cubit.open('demo');
      expect(cubit.state.snapshot?.revision, 5);
      api.reply = (_) => ActionOutcome(
        OutcomeKind.done,
        opened: PipelineOpened.fromJson(_opened(revision: 3)),
      );
      await cubit.act(PipelineCaps.review, action, label: 'x');
      expect(cubit.state.snapshot?.revision, 5);
    });

    test('the expected revision and root go with each action', () async {
      PipelineAction? seen;
      api.openFrame = _opened(revision: 7);
      api.reply = (a) {
        seen = a;
        return const ActionOutcome(OutcomeKind.done);
      };
      await cubit.open('demo');
      await cubit.act(PipelineCaps.review, action, label: 'x');
      expect(seen!.params['expected_revision'], 7);
      expect(seen!.params['root'], 'demo');
    });
  });

  group('demo walk-through', () {
    late TerminalCubit terminal;
    late PipelineCubit cubit;

    setUp(() {
      terminal = TerminalCubit(_NoCredentials());
      cubit = PipelineCubit(DemoPipelineRepository(), terminal);
    });
    tearDown(() async {
      await cubit.close();
      await terminal.close();
    });

    Future<ActionOutcome> act(
      String type,
      Json params, [
      String cap = PipelineCaps.control,
    ]) => cubit.act(cap, PipelineAction(type, params, key: type), label: type);

    test('settle a tied UI review, generate issues and respect deps', () async {
      await cubit.loadList();
      expect(cubit.state.blueprints.where((b) => b.needsOwner), isNotEmpty);
      await cubit.open('mobile-pipeline');
      expect(cubit.state.snapshot!.waitingStage, 'ui');
      expect(
        (await act('pipeline_review_decide', {
          'name': 'mobile-pipeline',
          'stage': 'ui',
          'verdict': 'setuju',
        }, PipelineCaps.review)).ok,
        isTrue,
      );
      expect(cubit.state.snapshot!.ui.status, 'disetujui');
      expect(
        (await act('pipeline_issues_start', {
          'name': 'mobile-pipeline',
          'agent': 'codex',
        })).ok,
        isTrue,
      );
      expect(cubit.state.snapshot!.cards, hasLength(3));
      final blocked = await act('pipeline_card_move', {
        'name': 'mobile-pipeline',
        'id': 'ISS-002',
        'status': 'dikerjakan',
      });
      expect(blocked.kind, OutcomeKind.failed);
      expect(blocked.message, contains('ISS-001'));
    });

    test('answering an interview question moves to the next one', () async {
      await cubit.loadList();
      final q = cubit.state.questions.single;
      await cubit.open(q.blueprint);
      final ok = await act('spec_answer', {
        'name': q.blueprint,
        'id': q.id,
        'answer': 'Transfer bank dan QRIS',
      }, PipelineCaps.interview);
      expect(ok.ok, isTrue);
      expect(cubit.state.spec!.question!.order, q.order + 1);
      expect(cubit.state.spec!.answers.last.answer, 'Transfer bank dan QRIS');
    });
  });
}
