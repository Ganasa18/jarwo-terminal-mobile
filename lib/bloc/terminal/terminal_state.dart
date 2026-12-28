import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_permission.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/agent_profile.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/workspace.dart';

part 'terminal_state.freezed.dart';

enum ConnectionPhase {
  unpaired,
  connecting,
  authenticating,
  connected,
  reconnecting,
}

/// `equal: false`: every emit reaches the listeners, also when only the
/// contents of a list changed. The lists come from the PC's frames as they are.
///
/// An error belongs to one step: `copyWith(error: null)` unless it stays.
@Freezed(equal: false, makeCollectionsUnmodifiable: false)
abstract class TerminalState with _$TerminalState {
  const factory TerminalState({
    @Default(ConnectionPhase.unpaired) ConnectionPhase phase,
    @Default('') String pc,
    @Default('') String device,
    @Default('') String url,
    String? error,
    @Default(<TerminalSession>[]) List<TerminalSession> sessions,
    @Default(<String>{}) Set<String> answeredSessions,
    @Default(<AgentProfile>[]) List<AgentProfile> agents,
    @Default(<Workspace>[]) List<Workspace> workspaces,
    @Default(<String>{}) Set<String> capabilities,
    @Default(<Json>[]) List<Json> usage,
    @Default(<AgentPermission>[]) List<AgentPermission> permissions,
    @Default(<String>{}) Set<String> answeringPermissions,

    /// When the PC last sent its session list (0: not since the app started).
    /// While offline, everything shown is as of this time.
    @Default(0) int syncedMs,
  }) = _TerminalState;

  const TerminalState._();

  bool hasFinishedReply(TerminalSession session) =>
      session.alive &&
      session.status == 'idle' &&
      answeredSessions.contains(session.id);

  bool isFinished(TerminalSession session) =>
      !session.alive || session.status == 'done' || hasFinishedReply(session);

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
}
