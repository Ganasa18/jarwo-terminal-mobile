import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_state.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/cubit/safe_cubit.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_permission.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/design.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/agent_profile.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/pairing_code.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/saved_pc.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_chunk.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/workspace.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/serial_credential_repository.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/pc/pc_client.dart';

/// Owns one PC connection. Outgoing commands are never buffered or replayed.
class TerminalCubit extends SafeCubit<TerminalState> implements PcClient {
  TerminalCubit(CredentialRepository credentials, {Duration? retryDelay})
    : _credentials = SerialCredentialRepository(credentials),
      _retryDelay = retryDelay,
      super(const TerminalState());
  final CredentialRepository _credentials;
  final Duration? _retryDelay;
  final _output = StreamController<TerminalChunk>.broadcast();
  Stream<TerminalChunk> get output => _output.stream;
  final _activity = StreamController<Json>.broadcast();
  Stream<Json> get activity => _activity.stream;

  /// Designs an agent shows the owner (`tampilkan_desain`), as they come.
  final _designs = StreamController<DesignSet>.broadcast();
  final _qa = StreamController<Json>.broadcast();
  Stream<Json> get qaUpdates => _qa.stream;

  /// Sessions whose automatic tests changed; '' when some news was missed.
  final _tests = StreamController<String>.broadcast();
  Stream<String> get testUpdates => _tests.stream;
  Stream<DesignSet> get designs => _designs.stream;

  /// Permissions the PC accepted this phone's answer to, with that answer.
  Stream<(AgentPermission, String)> get answered => _answered.stream;
  final _answered = StreamController<(AgentPermission, String)>.broadcast();

  /// Pipeline and interview changes the PC announces (`pipeline_changed`,
  /// `spec_question`, `spec_question_done`). Consumers fetch fresh state.
  final _pipelineEvents = StreamController<Json>.broadcast();
  @override
  Stream<Json> get pipelineEvents => _pipelineEvents.stream;
  @override
  Set<String> get capabilities => state.capabilities;
  final Set<String> _seenActivity = {};
  final _turnMarkers = <String, String>{};
  WebSocket? _socket;
  Timer? _retry, _authTimer;
  SavedPc? _saved;
  String? _attached;
  final Map<String, int> _sequences = {};
  final Set<String> _awaitingSnapshot = {};
  final Map<String, Completer<Json>> _requests = {};
  int _generation = 0, _attempt = 0, _requestCounter = 0;
  bool _closing = false;

  Future<void> restore() async {
    final generation = _generation;
    try {
      final saved = await _credentials.read();
      if (_closing || generation != _generation) return;
      _saved = saved;
      if (_saved != null) await _connect(Uri.parse(_saved!.url));
    } on Object {
      if (_closing || generation != _generation) return;
      emit(
        state.copyWith(error: 'Penyimpanan aman tidak bisa dibuka. Coba lagi.'),
      );
    }
  }

  Future<void> pair(PairingCode code, String name) async {
    _saved = null;
    _attached = null;
    _turnMarkers.clear();
    await _disconnect();
    final generation = _generation;
    emit(
      TerminalState(
        phase: ConnectionPhase.connecting,
        url: code.url.toString(),
      ),
    );
    try {
      await _credentials.clear();
    } on Object {
      if (generation == _generation && !_closing) {
        emit(
          state.copyWith(
            phase: ConnectionPhase.unpaired,
            error: 'Penyimpanan aman tidak bisa dibuka. Coba lagi.',
          ),
        );
      }
      return;
    }
    if (generation != _generation || _closing) return;
    await _connect(
      code.url,
      pair: code,
      name: name.trim().isEmpty ? 'HP' : name.trim(),
    );
  }

  Future<void> retryNow() async {
    final saved = _saved;
    if (saved == null) return;
    await _disconnect();
    await _connect(Uri.parse(saved.url));
  }

  Future<void> forget() async {
    _saved = null;
    _attached = null;
    _turnMarkers.clear();
    await _disconnect();
    final generation = _generation;
    await _credentials.clear();
    if (generation != _generation || _closing) return;
    emit(const TerminalState());
  }

  Future<void> _connect(
    Uri url, {
    PairingCode? pair,
    String name = 'HP',
  }) async {
    if (_closing) return;
    _retry?.cancel();
    final generation = ++_generation;
    emit(
      state.copyWith(
        phase: _attempt == 0
            ? ConnectionPhase.connecting
            : ConnectionPhase.reconnecting,
        url: url.toString(),
        error: null,
      ),
    );
    try {
      final socket = await WebSocket.connect(
        url.toString(),
      ).timeout(const Duration(seconds: 12));
      if (generation != _generation || _closing) {
        await socket.close();
        return;
      }
      _socket = socket;
      socket.pingInterval = const Duration(seconds: 20);
      emit(state.copyWith(phase: ConnectionPhase.authenticating, error: null));
      // asyncMap preserves paired -> sessions ordering while secure storage writes.
      socket
          .asyncMap((Object? raw) async {
            if (generation == _generation) await _receive(raw, generation);
          })
          .listen(
            (_) {},
            onError: (Object e) {
              if (generation == _generation) _lost('Koneksi ke PC terputus.');
            },
            onDone: () {
              if (generation == _generation) _lost('Koneksi ke PC terputus.');
            },
          );
      socket.add(
        jsonEncode(
          pair != null
              ? {'type': 'pair', 'code': pair.code, 'name': name}
              : {'type': 'hello', 'token': _saved!.token},
        ),
      );
      _authTimer = Timer(const Duration(seconds: 15), () {
        if (generation == _generation) _lost('PC belum menjawab. Coba lagi.');
      });
    } on Object {
      if (generation == _generation) {
        _lost('PC tidak terjangkau. Periksa Tailscale dan Remote HP di Buddy.');
      }
    }
  }

  Future<void> _receive(Object? raw, int generation) async {
    if (raw is! String) return;
    Json frame;
    try {
      final value = jsonDecode(raw);
      if (value is! Json) return;
      frame = value;
    } on FormatException {
      emit(state.copyWith(error: 'PC mengirim pesan yang tidak valid.'));
      return;
    }
    final type = text(frame, 'type');
    if (type == 'paired') {
      final token = text(frame, 'token');
      if (token.isEmpty) {
        _lost('Token pairing kosong.');
        return;
      }
      final saved = SavedPc(url: state.url, token: token);
      await _credentials.save(saved);
      if (generation != _generation || _closing) return;
      _saved = saved;
    } else if (type == 'sessions') {
      // The whole list is newer than any session change still held back.
      _pendingSessions.clear();
      _authTimer?.cancel();
      _attempt = 0;
      final first = !state.connected;
      final sessions = objects(
        frame['sessions'],
      ).map(TerminalSession.fromJson).toList();
      _turnMarkers.removeWhere((id, _) => !sessions.any((s) => s.id == id));
      emit(
        state.copyWith(
          phase: ConnectionPhase.connected,
          pc: text(frame, 'pc'),
          device: text(frame, 'device'),
          syncedMs: DateTime.now().millisecondsSinceEpoch,
          sessions: sessions,
          answeredSessions: _retainAnswered(sessions),
          workspaces: objects(
            frame['workspaces'],
          ).map(Workspace.fromJson).toList(),
          capabilities: Set.of(
            (frame['capabilities'] as List? ?? []).whereType<String>(),
          ),
          permissions: objects(
            frame['permissions'],
          ).map(AgentPermission.fromJson).toList(),
          error: null,
        ),
      );
      if (first) {
        send({'type': 'agents'});
        if (state.capabilities.contains('usage')) send({'type': 'usage'});
        if (_attached != null) _snapshot(_attached!);
      }
    } else if (type == 'session_event') {
      final identity = text(frame, 'event_id');
      if (identity.isNotEmpty &&
          text(frame, 'id').isNotEmpty &&
          const ['done', 'error', 'question'].contains(text(frame, 'kind')) &&
          _seenActivity.add(identity)) {
        if (_seenActivity.length > 512) {
          _seenActivity.remove(_seenActivity.first);
        }
        if (text(frame, 'kind') == 'done') {
          _markAnswered(text(frame, 'id'));
        }
        _activity.add(frame);
      }
    } else if (type == 'qa_changed' && frame['run'] is Json) {
      _qa.add(frame['run'] as Json);
    } else if (type == 'uji_changed') {
      _tests.add(text(frame, 'id'));
    } else if (type == 'design') {
      if (frame['design'] is Json) {
        _designs.add(DesignSet.fromJson(frame['design'] as Json));
      }
    } else if (const [
      'pipeline_changed',
      'spec_question',
      'spec_question_done',
    ].contains(type)) {
      _pipelineEvents.add(frame);
    } else if (type == 'permissions') {
      emit(
        state.copyWith(
          permissions: objects(
            frame['permissions'],
          ).map(AgentPermission.fromJson).toList(),
          error: null,
        ),
      );
    } else if (type == 'permission') {
      if (frame['permission'] is Json) {
        final permission = AgentPermission.fromJson(
          frame['permission'] as Json,
        );
        emit(
          state.copyWith(
            permissions: [
              for (final p in state.permissions)
                if (p.permissionId != permission.permissionId) p,
              permission,
            ],
            error: null,
          ),
        );
      }
    } else if (type == 'permission_settled') {
      emit(
        state.copyWith(
          permissions: [
            for (final p in state.permissions)
              if (p.permissionId != text(frame, 'permission_id')) p,
          ],
          error: null,
        ),
      );
    } else if (type == 'session') {
      if (frame['session'] is Json) {
        final session = TerminalSession.fromJson(frame['session'] as Json);
        _pendingSessions[session.id] = session;
        // A busy agent sends one per tool call: every screen watching the
        // state rebuilds once per window instead of once per frame.
        if (_sessionThrottle == null) {
          _flushSessions();
          _sessionThrottle = Timer.periodic(sessionThrottle, (timer) {
            if (_pendingSessions.isEmpty) {
              timer.cancel();
              _sessionThrottle = null;
            } else {
              _flushSessions();
            }
          });
        }
      }
    } else if (type == 'agents') {
      emit(
        state.copyWith(
          agents: objects(frame['agents'])
              .map(AgentProfile.fromJson)
              .where((a) => a.found && a.enabled)
              .toList(),
          error: null,
        ),
      );
    } else if (type == 'usage') {
      emit(state.copyWith(usage: objects(frame['usage']), error: null));
    } else if (type == 'snapshot' || type == 'output') {
      final id = text(frame, 'id');
      if (id != _attached) return;
      final seq = number(frame, 'seq');
      final data = text(frame, 'data');
      if (type == 'snapshot') {
        _awaitingSnapshot.remove(id);
        _sequences[id] = seq;
        _output.add(TerminalChunk(id, data, snapshot: true));
      } else if (!_awaitingSnapshot.contains(id)) {
        final previous = _sequences[id];
        if (previous == null || seq - utf8.encode(data).length > previous) {
          _snapshot(id);
        } else if (seq > previous) {
          // Partially overlapping frames cannot safely be sliced as Dart UTF-16.
          if (seq - utf8.encode(data).length < previous) {
            _snapshot(id);
            return;
          }
          _sequences[id] = seq;
          _output.add(TerminalChunk(id, data));
        }
      }
    } else if (type == 'lagged') {
      _qa.add(const {});
      _tests.add('');
      if (_attached != null) _snapshot(_attached!);
      send({'type': 'sessions'});
      if (state.capabilities.contains('permissions')) {
        send({'type': 'permissions'});
      }
      // Pipeline events may have been dropped too: refetch what is shown.
      _pipelineEvents.add(const {'type': 'pipeline_changed'});
    } else if (type == 'error') {
      final message = text(frame, 'message', 'Terjadi kesalahan di PC.');
      if (!state.connected) {
        _saved = null;
        await _credentials.clear();
        if (generation != _generation || _closing) return;
        await _disconnect();
        emit(state.copyWith(phase: ConnectionPhase.unpaired, error: message));
      } else {
        emit(state.copyWith(error: message));
      }
    }
    final request = _requests.remove(text(frame, 'request_id'));
    if (request != null && !request.isCompleted) {
      if (type == 'error') {
        request.completeError(StateError(text(frame, 'message')));
      } else {
        request.complete(frame);
      }
    }
  }

  void send(Json frame) {
    if (!state.connected || _socket == null) {
      throw StateError('PC terputus. Tunggu hingga tersambung kembali.');
    }
    _socket!.add(jsonEncode(frame));
  }

  void refresh() {
    send({'type': 'sessions'});
    send({'type': 'agents'});
    if (state.capabilities.contains('usage')) send({'type': 'usage'});
  }

  Set<String> _retainAnswered(List<TerminalSession> sessions) => {
    for (final session in sessions)
      if (state.answeredSessions.contains(session.id) &&
          !(session.status == 'busy' &&
              state.session(session.id)?.status != 'busy'))
        session.id,
  };

  void _markAnswered(String id) {
    if (state.session(id) == null || state.answeredSessions.contains(id)) {
      return;
    }
    emit(
      state.copyWith(
        answeredSessions: {...state.answeredSessions, id},
        error: null,
      ),
    );
  }

  /// Ignores a completion footer left in scrollback from an earlier turn.
  void observeTerminalCompletion(
    String id,
    String marker, {
    required bool snapshot,
  }) {
    if (_turnMarkers[id] == marker) return;
    _turnMarkers[id] = marker;
    if (!snapshot || state.session(id)?.status == 'idle') _markAnswered(id);
  }

  void attach(String id) {
    if (_attached != null && _attached != id && state.connected) {
      send({'type': 'detach', 'id': _attached});
    }
    _attached = id;
    if (state.connected) _snapshot(id);
  }

  void _snapshot(String id) {
    _awaitingSnapshot.add(id);
    send({'type': 'attach', 'id': id});
  }

  void detach(String id) {
    if (_attached != id) return;
    if (state.connected) send({'type': 'detach', 'id': id});
    _attached = null;
    _sequences.remove(id);
    _awaitingSnapshot.remove(id);
  }

  void sendInput(String id, String data) {
    if (utf8.encode(data).length > 64 * 1024) {
      throw ArgumentError('Pesan maksimal 64 KB.');
    }
    send({'type': 'input', 'id': id, 'data': data});
  }

  /// One shared answer path for the home row, chat card and notification.
  Future<void> answerPermission(
    AgentPermission permission,
    String decision,
  ) async {
    final current = state.permissionFor(permission.sessionId);
    if (!state.connected ||
        !state.capabilities.contains('permissions') ||
        current == null ||
        current.permissionId != permission.permissionId ||
        !current.actionableAt(DateTime.now().millisecondsSinceEpoch) ||
        !current.options.contains(decision) ||
        state.answeringPermissions.contains(permission.permissionId)) {
      throw StateError(
        'Permintaan izin tidak aktif. Muat ulang status dari PC.',
      );
    }
    emit(
      state.copyWith(
        answeringPermissions: {
          ...state.answeringPermissions,
          permission.permissionId,
        },
        error: null,
      ),
    );
    try {
      final result = await request('permission_answer', {
        'id': permission.sessionId,
        'permission_id': permission.permissionId,
        'decision': decision,
      });
      if (result['accepted'] != true) {
        throw StateError('Izin sudah dijawab atau kedaluwarsa.');
      }
      _answered.add((permission, decision));
      emit(
        state.copyWith(
          permissions: [
            for (final p in state.permissions)
              if (p.permissionId != permission.permissionId) p,
          ],
          error: null,
        ),
      );
    } on Object {
      if (_closing) rethrow;
      // An uncertain answer must never leave the same stale button actionable.
      emit(
        state.copyWith(
          permissions: [
            for (final p in state.permissions)
              if (p.permissionId != permission.permissionId) p,
          ],
          error: null,
        ),
      );
      if (state.connected) send({'type': 'permissions'});
      rethrow;
    } finally {
      if (!_closing) {
        emit(
          state.copyWith(
            answeringPermissions: {...state.answeringPermissions}
              ..remove(permission.permissionId),
            error: null,
          ),
        );
      }
    }
  }

  void acknowledgePermission(AgentPermission permission) {
    if (state.connected &&
        state.capabilities.contains('permissions') &&
        state.permissionFor(permission.sessionId)?.permissionId ==
            permission.permissionId) {
      send({
        'type': 'permission_ack',
        'id': permission.sessionId,
        'permission_id': permission.permissionId,
      });
    }
  }

  /// Sends distinct key events through Buddy. Keeping `/model`, arrows and
  /// Enter separate matters to interactive TUIs such as Codex.
  void sendKeys(String id, List<String> keys) {
    final bytes = keys.fold<int>(
      0,
      (sum, key) => sum + utf8.encode(key).length,
    );
    if (keys.isEmpty || keys.length > 64 || bytes > 64 * 1024) {
      throw ArgumentError('Urutan tombol tidak valid.');
    }
    send({'type': 'keys', 'id': id, 'keys': keys});
  }

  Future<TerminalSession> spawn(String agent, String cwd) async {
    if (state.capabilities.contains('rpc')) {
      final frame = await request('spawn', {
        'agent': agent,
        'cwd': cwd,
        'cols': 80,
        'rows': 30,
      });
      return TerminalSession.fromJson(frame['session'] as Json);
    }
    // Legacy server has no request IDs. Discover the new session from its list;
    // the optional first prompt stays in the editor for explicit user sending.
    final existing = state.sessions.map((s) => s.id).toSet();
    final completed = Completer<TerminalSession>();
    final subscription = stream.listen((next) {
      for (final s in next.sessions) {
        if (!existing.contains(s.id) &&
            s.agent == agent &&
            s.cwd == cwd &&
            !completed.isCompleted) {
          completed.complete(s);
        }
      }
      if ((!next.connected || next.error != null) && !completed.isCompleted) {
        completed.completeError(StateError(next.error ?? 'Koneksi terputus.'));
      }
    });
    try {
      send({
        'type': 'spawn',
        'agent': agent,
        'cwd': cwd,
        'cols': 80,
        'rows': 30,
      });
      return await completed.future.timeout(const Duration(seconds: 30));
    } finally {
      await subscription.cancel();
    }
  }

  /// Stops the session if it runs, then removes it from the PC's list.
  Future<void> forgetSession(String id) async {
    await request('forget', {'id': id}, const Duration(seconds: 15));
    detach(id);
    emit(
      state.copyWith(
        sessions: [
          for (final s in state.sessions)
            if (s.id != id) s,
        ],
        error: null,
      ),
    );
  }

  /// Extension RPCs are advertised by the PC; never guess support.
  @override
  Future<Json> request(
    String type, [
    Json params = const {},
    Duration timeout = const Duration(seconds: 30),
  ]) async {
    final id = 'm${++_requestCounter}';
    final completer = Completer<Json>();
    _requests[id] = completer;
    try {
      send({'type': type, ...params, 'request_id': id});
      return await completer.future.timeout(timeout);
    } finally {
      _requests.remove(id);
    }
  }

  void _lost(String error) {
    if (_closing) return;
    _generation++;
    _authTimer?.cancel();
    final socket = _socket;
    _socket = null;
    // Drain the close handshake; canceling the stream first leaves Dart's
    // WebSocket ping timer alive after switching or forgetting a PC.
    socket?.pingInterval = null;
    unawaited(socket?.close());
    _failRequests();
    if (_saved == null) {
      emit(state.copyWith(phase: ConnectionPhase.unpaired, error: error));
      return;
    }
    emit(state.copyWith(phase: ConnectionPhase.reconnecting, error: error));
    final seconds = 1 << (_attempt++).clamp(0, 5);
    _retry?.cancel();
    _retry = Timer(
      _retryDelay ?? Duration(seconds: seconds.clamp(1, 30)),
      () => unawaited(_connect(Uri.parse(_saved!.url))),
    );
  }

  void _failRequests() {
    for (final request in _requests.values) {
      if (!request.isCompleted) {
        request.completeError(
          StateError(
            'Koneksi terputus. Periksa hasil di PC sebelum mencoba lagi.',
          ),
        );
      }
    }
    _requests.clear();
  }

  /// The longest a session change waits before screens rebuild.
  static const sessionThrottle = Duration(milliseconds: 200);
  final _pendingSessions = <String, TerminalSession>{};
  Timer? _sessionThrottle;

  void _flushSessions() {
    if (_pendingSessions.isEmpty || isClosed) return;
    final changed = Map.of(_pendingSessions);
    _pendingSessions.clear();
    final sessions = [
      for (final s in state.sessions)
        if (!changed.containsKey(s.id)) s,
      ...changed.values,
    ];
    emit(
      state.copyWith(
        sessions: sessions,
        answeredSessions: _retainAnswered(sessions),
        error: null,
      ),
    );
  }

  Future<void> _disconnect() async {
    _sessionThrottle?.cancel();
    _sessionThrottle = null;
    _pendingSessions.clear();
    _generation++;
    _retry?.cancel();
    _authTimer?.cancel();
    final socket = _socket;
    _socket = null;
    socket?.pingInterval = null;
    unawaited(socket?.close());
    _failRequests();
  }

  @override
  Future<void> close() async {
    _closing = true;
    await _disconnect();
    await _output.close();
    await _activity.close();
    await _designs.close();
    await _answered.close();
    await _qa.close();
    await _tests.close();
    await _pipelineEvents.close();
    return super.close();
  }
}
