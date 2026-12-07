/// A live PC hook request. Session and permission IDs are separate from RPC IDs.
class AgentPermission {
  AgentPermission.fromJson(Map<String, dynamic> json)
    : sessionId = json['id'] is String ? json['id'] as String : '',
      permissionId = json['permission_id'] is String
          ? json['permission_id'] as String
          : '',
      tool = json['tool'] is String ? json['tool'] as String : '',
      command = json['command'] is String ? json['command'] as String : '',
      cwd = json['cwd'] is String ? json['cwd'] as String : '',
      reason = json['reason'] is String ? json['reason'] as String : '',
      deadlineMs = json['deadline_ms'] is num
          ? (json['deadline_ms'] as num).toInt()
          : 0,
      options = List.unmodifiable(
        json['options'] is List
            ? (json['options'] as List).whereType<String>()
            : <String>[],
      );

  final String sessionId, permissionId, tool, command, cwd, reason;
  final int deadlineMs;
  final List<String> options;

  bool expiredAt(int nowMs) => deadlineMs <= nowMs;
  bool actionableAt(int nowMs) =>
      sessionId.isNotEmpty &&
      permissionId.isNotEmpty &&
      tool.isNotEmpty &&
      tool != 'AskUserQuestion' &&
      !expiredAt(nowMs) &&
      options.isNotEmpty &&
      options.every((o) => o == 'allow' || o == 'deny');
}
