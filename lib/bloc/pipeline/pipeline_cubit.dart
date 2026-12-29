import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:jarwo_terminal_mobile/bloc/pipeline/pipeline_state.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/safe_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_action.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_caps.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/pipeline_opened.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/uncertain_action.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/pipeline/pipeline_repository.dart';

/// Pipeline on the phone: reads what the PC reports and sends the owner's
/// decisions. The PC enforces every gate; nothing here is queued or retried.
class PipelineCubit extends SafeCubit<PipelineState> {
  PipelineCubit(this._api, this._terminal, {int Function()? clock})
    : _clock = clock ?? (() => DateTime.now().millisecondsSinceEpoch),
      super(PipelineState(demo: _api.demo)) {
    _terminalWatch = _terminal.stream.listen(_onTerminal);
    _eventWatch = _api.events.listen(_onEvent);
    _onTerminal(_terminal.state);
  }

  final PipelineRepository _api;
  final TerminalCubit _terminal;
  final int Function() _clock;
  late final StreamSubscription<TerminalState> _terminalWatch;
  late final StreamSubscription<Json> _eventWatch;
  Timer? _listSoon, _openSoon;
  final _otherSoon = <String, Timer>{};

  /// Actions the PC carried out, with the question an answer was for.
  Stream<(PipelineAction, String)> get decided => _decided.stream;
  final _decided = StreamController<(PipelineAction, String)>.broadcast();

  /// Bumped when the workspace or blueprint changes: older replies are dropped.
  int _listGeneration = 0, _openGeneration = 0;

  PipelineRepository get api => _api;

  void _onTerminal(TerminalState t) {
    final online = _api.demo || t.connected;
    final wasOnline = state.online;
    var root = state.root;
    if (root.isEmpty || !t.workspaces.any((w) => w.path == root)) {
      if (t.workspaces.isNotEmpty) root = t.workspaces.first.path;
    }
    if (_api.demo && root.isEmpty) root = 'demo';
    final rootChanged = root != state.root;
    final others = {
      for (final w in t.workspaces)
        if (w.path != root) w.path,
    };
    emit(
      state.copyWith(online: online, capabilities: t.capabilities, root: root),
    );
    if (!online || !state.can(PipelineCaps.read)) return;
    if (!wasOnline || !setEquals(others, _others)) {
      _others = others;
      unawaited(_loadOthers());
    }
    if (!wasOnline || rootChanged) {
      unawaited(loadList());
      if (state.openName.isNotEmpty && !rootChanged) {
        unawaited(_subscribe(state.openName));
        unawaited(refreshOpen());
      }
      unawaited(_checkUncertain());
    }
  }

  void _onEvent(Json event) {
    final root = text(event, 'root');
    if (root.isNotEmpty && root != state.root) {
      _otherSoon[root]?.cancel();
      _otherSoon[root] = Timer(
        const Duration(milliseconds: 300),
        () => _loadOther(root),
      );
      return;
    }
    // Events only say "something changed": fetch, close together ones once.
    _listSoon?.cancel();
    _listSoon = Timer(const Duration(milliseconds: 300), () {
      unawaited(loadList());
    });
    final name = text(event, 'name');
    if (state.openName.isNotEmpty && (name.isEmpty || name == state.openName)) {
      _openSoon?.cancel();
      _openSoon = Timer(const Duration(milliseconds: 300), () {
        unawaited(refreshOpen());
      });
    }
  }

  Set<String> _others = const {};

  Future<void> loadEverywhere() async {
    await loadList();
    await _loadOthers();
  }

  /// One after the other: a PC may have many workspaces.
  Future<void> _loadOthers() async {
    for (final root in _others.toList()) {
      if (isClosed || !state.online) return;
      await _loadOther(root);
    }
  }

  Future<void> _loadOther(String root) async {
    if (!_others.contains(root) || !state.online) return;
    try {
      final list = await _api.list(root);
      // It may have become the workspace on screen meanwhile.
      if (isClosed || root == state.root) return;
      emit(state.copyWith(elsewhere: {...state.elsewhere, root: list}));
    } on Object {
      // Asked again with its next change or the next connection.
    }
  }

  void selectRoot(String root) {
    if (root == state.root) return;
    final previous = state.openName;
    final known = state.elsewhere[root];
    _others = {..._others, state.root}..remove(root);
    if (previous.isNotEmpty) unawaited(_unsubscribe(previous));
    _openGeneration++;
    emit(
      state.copyWith(
        root: root,
        blueprints: known?.blueprints ?? const [],
        questions: known?.questions ?? const [],
        setup: known?.setup,
        elsewhere: {
          ...state.elsewhere,
          if (state.root.isNotEmpty)
            state.root: PipelineList(
              state.blueprints,
              state.questions,
              state.setup,
            ),
        }..remove(root),
        openName: '',
        snapshot: null,
        spec: null,
      ),
    );
    unawaited(loadList());
  }

  Future<void> loadList() async {
    if (!state.online || state.root.isEmpty || !state.can(PipelineCaps.read)) {
      return;
    }
    final generation = ++_listGeneration;
    final root = state.root;
    emit(state.copyWith(listLoading: true, listError: null));
    try {
      final list = await _api.list(root);
      if (generation != _listGeneration || isClosed) return;
      emit(
        state.copyWith(
          blueprints: list.blueprints,
          questions: list.questions,
          setup: list.setup,
          listLoading: false,
          listSyncedMs: _clock(),
        ),
      );
    } on Object catch (error) {
      if (generation != _listGeneration || isClosed) return;
      emit(state.copyWith(listLoading: false, listError: _message(error)));
    }
  }

  Future<void> open(String name) async {
    if (state.openName != name) {
      if (state.openName.isNotEmpty) unawaited(_unsubscribe(state.openName));
      _openGeneration++;
      emit(
        state.copyWith(
          openName: name,
          snapshot: null,
          spec: null,
          openError: null,
          openSyncedMs: 0,
        ),
      );
      unawaited(_subscribe(name));
    }
    await refreshOpen();
  }

  void leave(String name) {
    if (state.openName != name) return;
    unawaited(_unsubscribe(name));
    _openGeneration++;
    emit(state.copyWith(openName: '', snapshot: null, spec: null));
  }

  Future<void> refreshOpen() async {
    final name = state.openName;
    if (name.isEmpty || !state.online || !state.can(PipelineCaps.read)) return;
    final generation = ++_openGeneration;
    emit(state.copyWith(openLoading: true, openError: null));
    try {
      final opened = await _api.open(state.root, name);
      if (generation != _openGeneration || isClosed) return;
      _applyOpened(opened);
    } on Object catch (error) {
      if (generation != _openGeneration || isClosed) return;
      emit(state.copyWith(openLoading: false, openError: _message(error)));
    }
  }

  void _applyOpened(PipelineOpened opened) {
    final current = state.snapshot;
    final next = opened.snapshot;
    // A reply older than what is on screen must not replace it.
    final keep =
        next != null &&
        current != null &&
        next.revision > 0 &&
        next.revision < current.revision;
    emit(
      state.copyWith(
        snapshot: keep || next == null ? current : next,
        spec: opened.spec ?? state.spec,
        openLoading: false,
        openSyncedMs: _clock(),
      ),
    );
  }

  Future<void> _subscribe(String name) async {
    if (!state.online || _api.demo) return;
    try {
      await _api.subscribe(state.root, name);
    } on Object {
      // Older PCs without push: the owner still refreshes by pulling.
    }
  }

  Future<void> _unsubscribe(String name) async {
    if (!state.online || _api.demo) return;
    try {
      await _api.unsubscribe(state.root, name);
    } on Object {
      // The PC drops subscriptions with the connection anyway.
    }
  }

  /// One tap, one operation. Returns how it ended; an unknown result stays
  /// listed until the PC confirms it by its operation id.
  Future<ActionOutcome> act(
    String capability,
    PipelineAction action, {
    required String label,
  }) async {
    if (!state.canAct(capability)) {
      return const ActionOutcome(
        OutcomeKind.failed,
        message: 'PC terputus atau belum mendukung tindakan ini.',
      );
    }
    if (state.busy.contains(action.key)) {
      return const ActionOutcome(
        OutcomeKind.failed,
        message: 'Tindakan ini masih dikirim.',
      );
    }
    final operationId = newOperationId();
    final blueprint = text(action.params, 'name', state.openName);
    final root = text(action.params, 'root', state.root);
    bool onScreen() => root == state.root && blueprint == state.openName;
    final question = action.type == 'spec_answer'
        ? state.questionFor(blueprint)?.question ?? ''
        : '';
    emit(state.copyWith(busy: {...state.busy, action.key}));
    try {
      final sent = PipelineAction(action.type, {
        'root': state.root,
        // A decision on one task names that task's version instead.
        if (onScreen() &&
            !action.params.containsKey('expected_updated') &&
            state.snapshot != null &&
            state.snapshot!.revision > 0)
          'expected_revision': state.snapshot!.revision,
        ...action.params,
      }, key: action.key);
      final outcome = await _api.act(sent, operationId);
      if (isClosed) return outcome;
      switch (outcome.kind) {
        case OutcomeKind.done:
          _decided.add((sent, question));
          if (outcome.opened != null && onScreen()) {
            _applyOpened(outcome.opened!);
          } else {
            unawaited(refreshOpen());
          }
          unawaited(root == state.root ? loadList() : _loadOther(root));
        case OutcomeKind.unknown:
          emit(
            state.copyWith(
              uncertain: [
                ...state.uncertain,
                UncertainAction(
                  operationId: operationId,
                  label: label,
                  blueprint: blueprint,
                  sentMs: _clock(),
                ),
              ],
            ),
          );
        case OutcomeKind.failed:
          // The PC may have changed meanwhile: show its current state.
          unawaited(refreshOpen());
          unawaited(root == state.root ? loadList() : _loadOther(root));
      }
      return outcome;
    } finally {
      if (!isClosed) {
        emit(state.copyWith(busy: {...state.busy}..remove(action.key)));
      }
    }
  }

  /// Asks the PC what happened to each uncertain action.
  Future<void> _checkUncertain() async {
    for (final pending in [...state.uncertain]) {
      if (!state.online) return;
      try {
        final outcome = await _api.status(pending.operationId);
        if (isClosed || outcome.kind == OutcomeKind.unknown) continue;
        emit(
          state.copyWith(
            uncertain: [
              for (final u in state.uncertain)
                if (u.operationId != pending.operationId) u,
            ],
            openError: outcome.kind == OutcomeKind.failed
                ? '${pending.label}: ${outcome.message}'
                : state.openError,
          ),
        );
        if (outcome.opened != null && pending.blueprint == state.openName) {
          _applyOpened(outcome.opened!);
        }
      } on Object {
        // Still unknown; checked again on the next reconnect.
      }
    }
  }

  /// The owner checked the session on the PC and closes the notice.
  void dismissUncertain(String operationId) => emit(
    state.copyWith(
      uncertain: [
        for (final u in state.uncertain)
          if (u.operationId != operationId) u,
      ],
    ),
  );

  String _message(Object error) => switch (error) {
    StateError(:final message) => message,
    TimeoutException() => 'Waktu tunggu habis. Coba lagi.',
    _ => error.toString(),
  };

  @override
  Future<void> close() async {
    _listSoon?.cancel();
    _openSoon?.cancel();
    for (final t in _otherSoon.values) {
      t.cancel();
    }
    await _decided.close();
    await _terminalWatch.cancel();
    await _eventWatch.cancel();
    return super.close();
  }
}
