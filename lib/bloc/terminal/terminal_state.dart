import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_permission.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/agent_profile.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/workspace.dart';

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
