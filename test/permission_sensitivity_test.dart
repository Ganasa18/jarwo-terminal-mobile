import 'package:flutter_test/flutter_test.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/agent_permission.dart';

void main() {
  test('destructive and publishing commands need a second confirmation', () {
    for (final command in [
      'rm -rf build',
      'git push origin main',
      'git push --force',
      'git reset --hard HEAD~1',
      'git branch -D feature',
      'git commit -m "x"',
      'Remove-Item -Recurse dist',
      'psql -c "DROP TABLE users"',
      'npm publish',
    ]) {
      expect(isSensitiveCommand(command), isTrue, reason: command);
    }
  });

  test('ordinary reads, builds and tests do not', () {
    for (final command in [
      'flutter test',
      'git status',
      'git diff --stat',
      'git apply banner.patch',
      'ls -la',
      'cargo build --release',
      'grep -rn reform lib',
    ]) {
      expect(isSensitiveCommand(command), isFalse, reason: command);
    }
  });
}
