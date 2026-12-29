import 'package:jarwo_terminal_mobile/core/utils/json.dart';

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

  /// Whole minutes since it started; 0 when the PC did not say.
  int get minutes => startedMs <= 0
      ? 0
      : (DateTime.now().millisecondsSinceEpoch - startedMs) ~/ 60000;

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

/// Sessions in a stable order: newest started first, then by id. Sorting by
/// the last output made running sessions and their folders swap places.
int bySessionStart(TerminalSession a, TerminalSession b) {
  final started = b.startedMs.compareTo(a.startedMs);
  return started != 0 ? started : a.id.compareTo(b.id);
}
