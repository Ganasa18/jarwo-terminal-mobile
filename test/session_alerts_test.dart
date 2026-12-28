import 'package:jarwo_terminal_mobile/core/services/alert/session_alerts.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';
import 'package:test/test.dart';

TerminalSession session(
  String status, {
  String id = 's1',
  int at = 1,
  String detail = '',
}) => TerminalSession.fromJson({
  'id': id,
  'state': status,
  'alive': true,
  'last_ms': at,
  'detail': detail,
});

void main() {
  test(
    'hook notification identities use reconnect baseline and detect consecutive asks',
    () {
      final tracker = PermissionAlerts();
      expect(tracker.update(true, ['p1']), isEmpty);
      expect(tracker.update(true, ['p1', 'p2']), ['p2']);
      expect(tracker.update(true, ['p1', 'p2']), isEmpty);
      tracker.update(false, ['p1', 'p2']);
      expect(tracker.update(true, ['p2', 'p3']), isEmpty);
      expect(tracker.update(true, ['p3', 'p4']), ['p4']);
    },
  );
  test('first sync is baseline and repeated frames do not notify', () {
    final tracker = SessionAlerts();
    expect(tracker.update([session('ask')]), isEmpty);
    expect(tracker.update([session('ask')]), isEmpty);
    expect(tracker.update([session('busy')]), isEmpty);
    expect(tracker.update([session('ask')]).single.kind, AlertKind.question);
    expect(tracker.update([session('ask')]), isEmpty);
  });

  test('completion and error notify only on transitions', () {
    final tracker = SessionAlerts()..update([session('busy')]);
    expect(tracker.update([session('done')]).single.kind, AlertKind.done);
    expect(tracker.update([session('done', at: 2)]), isEmpty);
    expect(tracker.update([session('error')]).single.kind, AlertKind.error);
  });

  test('reconnect establishes fresh baseline without old notifications', () {
    final tracker = SessionAlerts()..update([session('busy')]);
    tracker.disconnect();
    expect(tracker.update([session('done')]), isEmpty);
    expect(tracker.update([session('busy')]), isEmpty);
    expect(tracker.update([session('done')]), hasLength(1));
  });

  test(
    'new sessions can notify after initial baseline, deleted ones are forgotten',
    () {
      final tracker = SessionAlerts()..update([]);
      expect(tracker.update([session('ask')]), hasLength(1));
      tracker.update([]);
      expect(tracker.update([session('done')]), isEmpty);
    },
  );

  test(
    'legacy ask detail changes cannot identify another permission safely',
    () {
      final tracker = SessionAlerts()..update([session('busy')]);
      expect(tracker.update([session('ask', detail: 'A')]), hasLength(1));
      expect(tracker.update([session('ask', at: 2, detail: 'B')]), isEmpty);
    },
  );
}
