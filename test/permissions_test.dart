import 'package:jarwo_terminal_mobile/domain/models/session/agent_permission.dart';
import 'package:test/test.dart';

void main() {
  test('parses actual hook identity and expiry without inventing options', () {
    final p = AgentPermission.fromJson({
      'permission_id': 'p1',
      'id': 's1',
      'tool': 'Bash',
      'command': 'npm run build',
      'deadline_ms': 5000,
      'options': ['allow', 'deny'],
    });
    expect(p.sessionId, 's1');
    expect(p.permissionId, 'p1');
    expect(p.options, ['allow', 'deny']);
    expect(p.expiredAt(4999), isFalse);
    expect(p.expiredAt(5000), isTrue);
    expect(AgentPermission.fromJson({'id': 's1'}).actionableAt(0), isFalse);
  });

  test('unknown options and question tools cannot become allow buttons', () {
    final p = AgentPermission.fromJson({
      'permission_id': 'p',
      'id': 's',
      'deadline_ms': 100,
      'tool': 'AskUserQuestion',
      'options': ['allow', 'deny', 'unknown'],
    });
    expect(p.actionableAt(1), isFalse);
  });
}
