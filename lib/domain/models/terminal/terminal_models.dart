import 'package:jarwo_terminal_mobile/domain/models/session/agent_permission.dart';

export 'package:jarwo_terminal_mobile/domain/models/session/agent_permission.dart';

typedef Json = Map<String, dynamic>;

String text(Json json, String key, [String fallback = '']) =>
    json[key] is String ? json[key] as String : fallback;
int number(Json json, String key) => (json[key] as num?)?.toInt() ?? 0;
List<Json> objects(Object? value) =>
    value is List ? value.whereType<Json>().toList(growable: false) : const [];

class TerminalSession {
  TerminalSession.fromJson(Json j)
    : id = text(j, 'id'),
      title = text(j, 'title', 'Terminal'),
      agent = text(j, 'agent'),
      cwd = text(j, 'cwd'),
      workspace = text(j, 'workspace'),
      branch = text(j, 'branch'),
      status = text(j, 'state', 'idle'),
      detail = text(j, 'detail'),
      alive = j['alive'] == true,
      startedMs = number(j, 'started_ms'),
      lastMs = number(j, 'last_ms'),
      turns = number(j, 'turns'),
      chain = List.unmodifiable(
        (j['chain'] as List? ?? []).whereType<String>(),
      );
  final String id, title, agent, cwd, workspace, branch, status, detail;
  final bool alive;
  final int startedMs, lastMs, turns;
  final List<String> chain;

  String get projectName {
    final name = workspace.trim();
    if (name.isNotEmpty) return name;
    return cwd
            .trim()
            .split(RegExp(r'[\\/]'))
            .where((part) => part.isNotEmpty)
            .lastOrNull ??
        '';
  }

  String get statusLabel => switch (status) {
    'busy' => 'bekerja',
    'ask' => 'minta izin',
    'done' => 'selesai',
    _ => alive ? 'menunggu' : 'terputus',
  };
}

class AgentProfile {
  AgentProfile.fromJson(Json j)
    : id = text(j, 'id'),
      name = text(j, 'name'),
      short = text(j, 'short', '>_'),
      color = text(j, 'color', '#899cac'),
      version = text(j, 'version'),
      runtime = text(j, 'runtime'),
      nvm = j['nvm'] == true,
      enabled = j['enabled'] == true,
      found = j['found'] == true,
      login = j['login'] is Json
          ? Map.unmodifiable(j['login'] as Json)
          : const {};
  final String id, name, short, color, version, runtime;
  final bool nvm, enabled, found;
  final Json login;
}

class Workspace {
  Workspace.fromJson(Json j)
    : name = text(j, 'name'),
      path = text(j, 'path'),
      branch = text(j, 'branch');
  final String name, path, branch;
}

enum ConnectionPhase {
  unpaired,
  connecting,
  authenticating,
  connected,
  reconnecting,
}

class TerminalState {
  const TerminalState({
    this.phase = ConnectionPhase.unpaired,
    this.pc = '',
    this.device = '',
    this.url = '',
    this.error,
    this.sessions = const [],
    this.answeredSessions = const {},
    this.agents = const [],
    this.workspaces = const [],
    this.capabilities = const {},
    this.usage = const [],
    this.permissions = const [],
    this.answeringPermissions = const {},
    this.syncedMs = 0,
  });
  final ConnectionPhase phase;

  /// When the PC last sent its session list (0: not since the app started).
  /// While offline, everything shown is as of this time.
  final int syncedMs;
  final String pc, device, url;
  final String? error;
  final List<TerminalSession> sessions;
  final Set<String> answeredSessions;

  bool hasFinishedReply(TerminalSession session) =>
      session.alive &&
      session.status == 'idle' &&
      answeredSessions.contains(session.id);

  bool isFinished(TerminalSession session) =>
      !session.alive || session.status == 'done' || hasFinishedReply(session);
  final List<AgentProfile> agents;
  final List<Workspace> workspaces;
  final Set<String> capabilities;
  final List<Json> usage;
  final List<AgentPermission> permissions;
  final Set<String> answeringPermissions;
  AgentPermission? permissionFor(String id) {
    for (final p in permissions) {
      if (p.sessionId == id) return p;
    }
    return null;
  }

  bool get connected => phase == ConnectionPhase.connected;
  TerminalSession? session(String id) {
    for (final s in sessions) {
      if (s.id == id) return s;
    }
    return null;
  }

  AgentProfile? agent(String id) {
    for (final a in agents) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// Older PCs kept a previous agent's default title after a handoff.
  /// Only replace an exact placeholder from this session's history.
  /// The PC names a session nobody named in Indonesian: "Codex baru".
  String sessionTitle(TerminalSession session, {bool english = false}) {
    final title = session.title.trim();
    final chain = session.chain;
    if (!title.endsWith(' baru')) return title;

    String name(String id) {
      final profile = agent(id)?.name.trim();
      if (profile != null && profile.isNotEmpty) return profile;
      // Session frames can arrive before the agent profiles.
      final base = id.split('@').first;
      return switch (base) {
        'claude' => 'Claude Code',
        'codex' => 'Codex',
        'opencode' => 'OpenCode',
        'pi' => 'Pi',
        'gemini' => 'Gemini CLI',
        'cursor' => 'Cursor Agent',
        'pwsh' => 'PowerShell',
        _ => base,
      };
    }

    final inherited = chain
        .take(chain.isEmpty ? 0 : chain.length - 1)
        .any((id) => title == '${name(id)} baru');
    final own = title == '${name(session.agent)} baru';
    if (!inherited && !own || session.agent.isEmpty) return title;
    final agentName = name(session.agent);
    return english ? 'New $agentName' : '$agentName baru';
  }

  TerminalState copy({
    ConnectionPhase? phase,
    String? pc,
    String? device,
    String? url,
    String? error,
    List<TerminalSession>? sessions,
    Set<String>? answeredSessions,
    List<AgentProfile>? agents,
    List<Workspace>? workspaces,
    Set<String>? capabilities,
    List<Json>? usage,
    List<AgentPermission>? permissions,
    Set<String>? answeringPermissions,
    int? syncedMs,
  }) => TerminalState(
    phase: phase ?? this.phase,
    pc: pc ?? this.pc,
    device: device ?? this.device,
    url: url ?? this.url,
    error: error,
    sessions: sessions ?? this.sessions,
    answeredSessions: answeredSessions ?? this.answeredSessions,
    agents: agents ?? this.agents,
    workspaces: workspaces ?? this.workspaces,
    capabilities: capabilities ?? this.capabilities,
    usage: usage ?? this.usage,
    permissions: permissions ?? this.permissions,
    answeringPermissions: answeringPermissions ?? this.answeringPermissions,
    syncedMs: syncedMs ?? this.syncedMs,
  );
}

class TerminalChunk {
  const TerminalChunk(this.id, this.data, {this.snapshot = false});
  final String id, data;
  final bool snapshot;
}

/// Sessions in a stable order: newest started first, then by id. Sorting by
/// the last output made running sessions and their folders swap places.
int bySessionStart(TerminalSession a, TerminalSession b) {
  final started = b.startedMs.compareTo(a.startedMs);
  return started != 0 ? started : a.id.compareTo(b.id);
}
