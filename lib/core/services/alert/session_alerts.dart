import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_session.dart';

enum AlertKind { question, done, error }

class PermissionAlerts {
  bool _connected = false;
  Set<String> _previous = {};

  List<String> update(bool connected, Iterable<String> identities) {
    if (!connected) {
      _connected = false;
      return const [];
    }
    final current = identities.toSet();
    final fresh = _connected
        ? current.difference(_previous).toList()
        : <String>[];
    _connected = true;
    _previous = current;
    return fresh;
  }
}

class SessionAlert {
  const SessionAlert(this.session, this.kind);
  final TerminalSession session;
  final AlertKind kind;
}

/// Legacy status transitions, with a fresh baseline after every disconnect.
/// Permission identities are handled separately by the structured hook path.
class SessionAlerts {
  Map<String, String>? _previous;

  void disconnect() => _previous = null;

  List<SessionAlert> update(List<TerminalSession> sessions) {
    final previous = _previous;
    _previous = {for (final s in sessions) s.id: s.status};
    if (previous == null) return const [];
    return [
      for (final session in sessions)
        if (previous[session.id] != session.status)
          if (switch (session.status) {
                'ask' => AlertKind.question,
                'done' when previous.containsKey(session.id) => AlertKind.done,
                'error' => AlertKind.error,
                _ => null,
              }
              case final kind?)
            SessionAlert(session, kind),
    ];
  }
}
