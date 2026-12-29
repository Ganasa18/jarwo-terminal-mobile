import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_log.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';

enum LogTone { plain, dim, good, warn, bad }

/// One line of the log in the owner's language, and how it is coloured.
(String, LogTone) logWords(InterfaceLanguage l, LogLine line) {
  final a = line.arg(0), b = line.arg(1);
  final phone = line.phone ? l.text(' dari HP', ' from the phone') : '';
  String note(String s) => s.isEmpty ? '' : ': $s';
  // The PC writes these reasons itself, in Indonesian.
  String why(String s) => l == InterfaceLanguage.indonesian ? note(s) : '';
  String after(String s) => s.isEmpty ? '' : ', $s';
  return switch (line.what) {
    'run' => (
      '${l.text('worker mulai', 'worker started')} ${_agent(line)}'
          '${line.arg(2).isEmpty ? '' : ' ${line.arg(2)}'}',
      LogTone.plain,
    ),
    'run_after' => (
      '${l.text('dependensi selesai, worker mulai', 'dependencies done, worker started')} '
          '${_agent(line)}',
      LogTone.plain,
    ),
    'review_run' => (
      '${l.text('reviewer mulai', 'reviewer started')} ${_agent(line)}',
      LogTone.plain,
    ),
    'qa_run' => (
      '${l.text('QA mulai', 'QA started')} ${_agent(line)}${after(line.arg(2))}',
      LogTone.plain,
    ),
    'working' => (
      '${l.text('dikerjakan', 'in progress')}${note(a)}',
      LogTone.plain,
    ),
    'done' => (
      l.text('worker selesai', 'worker done') +
          switch (a) {
            'queue' => l.text(', antre reviewer', ', waits for a reviewer'),
            'owner' => l.text(', menunggu kamu', ', waits for you'),
            'chain' => l.text(
              ', sesinya lanjut ke tugas berikutnya',
              ', its session goes on with the next task',
            ),
            _ => '',
          },
      LogTone.plain,
    ),
    'takes_over' => (
      l.text('memakai folder dan sesi $a', 'uses the folder and session of $a'),
      LogTone.plain,
    ),
    'takes_folder' => (
      l.text('memakai folder $a', 'uses the folder of $a'),
      LogTone.plain,
    ),
    'tests_run' => (
      l.text('Jarwo menjalankan tes', 'Jarwo runs the tests'),
      LogTone.plain,
    ),
    'tests_failed' => (
      l.text(
        'tes gagal, kembali ke worker',
        'tests failed, back to the worker',
      ),
      LogTone.bad,
    ),
    'passed' => (
      l.text('reviewer setuju', 'reviewer agreed') +
          (a == 'qa' ? l.text(', antre QA', ', waits for QA') : ''),
      LogTone.good,
    ),
    'passed_with' => (
      l.text('lulus bersama $a', 'passed together with $a'),
      LogTone.good,
    ),
    'qa_passed' => (l.text('QA lulus', 'QA passed'), LogTone.good),
    'approved' => (
      l.text('disetujui pemilik', 'approved by the owner') + phone,
      LogTone.good,
    ),
    'returned' => (
      '${l.text('reviewer minta revisi', 'reviewer asks for changes')} $a/$b',
      LogTone.warn,
    ),
    'qa_returned' => (
      '${l.text('QA minta revisi', 'QA asks for changes')} $a/$b',
      LogTone.warn,
    ),
    'owner_returned' => (
      '${l.text('pemilik minta revisi', 'the owner asks for changes')}'
          '$phone${note(a)}',
      LogTone.warn,
    ),
    'conflict' => (
      '${l.text('bentrok', 'conflict')} $a${note(b)}',
      LogTone.warn,
    ),
    'early_conflict' => (
      '${l.text('bentrok sebelum review', 'conflict before the review')} '
          '$a${note(b)}',
      LogTone.warn,
    ),
    'merged' => ('merge $a → $b', LogTone.good),
    'retry' => (
      l.text('dicoba lagi di sesi baru', 'tried again in a new session'),
      LogTone.warn,
    ),
    'blocked' => ('${l.text('terblokir', 'blocked')}${note(a)}', LogTone.bad),
    'cannot_run' => (
      '${l.text('agen berikutnya tidak bisa dijalankan', 'the next agent could not start')}'
          '${note(a)}',
      LogTone.bad,
    ),
    'agent_failed' => (
      '${l.text('$a gagal', '$a failed')}${why(b)}',
      LogTone.bad,
    ),
    'halted' => (
      '${l.text('berhenti, agen tidak bisa dijalankan', 'stopped, the agent could not start')}'
          '${note(a)}',
      LogTone.bad,
    ),
    'halted_blocked' => (
      l.text(
        'berhenti, $a tugas berturut-turut terblokir',
        'stopped, $a tasks blocked in a row',
      ),
      LogTone.bad,
    ),
    'requeued' => (
      '${l.text('kembali ke antrean', 'back in the queue')}${why(a)}',
      LogTone.warn,
    ),
    'resumed' => (
      l.text(
        'dilanjutkan setelah Jarwo dibuka lagi',
        'resumed after Jarwo was opened again',
      ),
      LogTone.plain,
    ),
    'new_talk' => (
      l.text(
        'percakapan lama tidak bisa dilanjutkan, sesi baru',
        'the old conversation could not go on, new session',
      ),
      LogTone.warn,
    ),
    'review_again' => (
      '${l.text('review diulang', 'review again')} $b/${line.arg(2)}${why(a)}',
      LogTone.warn,
    ),
    'qa_again' => (
      '${l.text('QA diulang dalam $b menit', 'QA again in $b min')} '
          '${line.arg(2)}/${line.arg(3)}${why(a)}',
      LogTone.warn,
    ),
    'qa_waits' => (
      '${l.text('QA menunggu', 'QA waits')}${why(a)}',
      LogTone.warn,
    ),
    'moved' => (
      l.text(
            'dipindah pemilik ke ${_status(l, a)}',
            'moved by the owner to ${_status(l, a)}',
          ) +
          phone +
          after(b.isEmpty ? '' : l.text('menunggu $b', 'waits for $b')),
      LogTone.plain,
    ),
    'to' => ('→ ${_status(l, a)}', LogTone.plain),
    'level' => ('${l.text('level', 'level')} $a${why(b)}', LogTone.plain),
    'created' => (
      l.text('dibuat pemilik', 'created by the owner') + phone,
      LogTone.plain,
    ),
    'folder_gone' => (
      l.text('worktree dihapus', 'worktree removed'),
      LogTone.plain,
    ),
    'folder_kept' => (
      l.text('worktree belum bisa dihapus', 'worktree could not be removed'),
      LogTone.warn,
    ),
    'folder_changed' => (
      l.text(
        'worktree disimpan, masih ada perubahan di dalamnya',
        'worktree kept, it still has changes in it',
      ),
      LogTone.warn,
    ),
    'started' => (
      l.text(
        'orchestrator mulai$phone, $a worker',
        'orchestrator started$phone, $a ${a == '1' ? 'worker' : 'workers'}',
      ),
      LogTone.plain,
    ),
    'stopped' => (
      l.text('orchestrator dijeda$phone', 'orchestrator paused$phone'),
      LogTone.plain,
    ),
    'paused' => (
      '${l.text('orchestrator dijeda', 'orchestrator paused')}${note(a)}',
      LogTone.bad,
    ),
    'quota' => (
      l.text(
        'dijeda, kuota $a $b% (batas ${line.arg(2)}%)',
        'paused, $a quota at $b% (limit ${line.arg(2)}%)',
      ),
      LogTone.warn,
    ),
    'quota_back' => (
      l.text('kuota pulih, lanjut', 'quota is back, going on'),
      LogTone.plain,
    ),
    'all_done' => (
      l.text('semua tugas selesai', 'all tasks done'),
      LogTone.good,
    ),
    'all_in' => (
      l.text('semua tugas ada di $a', 'all tasks are in $a'),
      LogTone.good,
    ),
    'nothing_left' => (
      l.text(
        'berhenti, tidak ada tugas yang bisa dijalankan',
        'stopped, no task can run',
      ),
      LogTone.warn,
    ),
    'issues' => (
      l.text('$a issue ditulis', '$a issues written'),
      LogTone.plain,
    ),
    'levels' => (
      l.text('$a issue diberi level model', 'model level set on $a issues'),
      LogTone.plain,
    ),
    'issues_asked' => (
      l.text('pemilik meminta issue baru', 'the owner asked for new issues') +
          phone,
      LogTone.plain,
    ),
    'cleared' => (
      l.text('Kanban dikosongkan pemilik', 'Kanban emptied by the owner') +
          phone,
      LogTone.plain,
    ),
    'stages' => (
      l.text('tahap diubah', 'steps changed') +
          l.text(', alur ${_onOff(l, a)}', ', flow ${_onOff(l, a)}') +
          l.text(', desain ${_onOff(l, b)}', ', design ${_onOff(l, b)}'),
      LogTone.plain,
    ),
    'phone' => (
      '${_onPhone(l, a)} ${l.text('dari HP', 'from the phone')}',
      LogTone.plain,
    ),
    'cmd' => ('\$ $a', LogTone.dim),
    'edit' => ('edit $a +$b -${line.arg(2)}', LogTone.dim),
    'tests_ok' => (
      l.text('tes lulus ', 'tests passed ') + _score(a),
      LogTone.good,
    ),
    'tests_bad' => (
      l.text('tes gagal ', 'tests failed ') + _score(a, failed: true),
      LogTone.bad,
    ),
    'used' => (
      '${switch (a) {
            'review' => 'reviewer',
            'qa' => 'QA',
            _ => a,
          }} ${_took(int.tryParse(b) ?? 0)}, ${_tokens(line.arg(2))} '
          '${l.text('token', 'tokens')}',
      LogTone.dim,
    ),
    'line' => (a, _toneOf(a)),
    // A kind from a newer PC: better raw than missing.
    _ => ([line.what, ...line.args].join(' '), LogTone.plain),
  };
}

String _status(InterfaceLanguage l, String s) => switch (s) {
  'dikerjakan' => l.text('dikerjakan', 'in progress'),
  'terblokir' => l.text('terblokir', 'blocked'),
  'selesai' => l.text('selesai', 'done'),
  'qa' => 'QA',
  _ => s,
};

String _onOff(InterfaceLanguage l, String s) =>
    s == 'on' ? l.text('aktif', 'on') : l.text('dilewati', 'skipped');

/// "claude sonnet-5-5": the profile without its Node version, the model
/// without the agent's name again.
String _agent(LogLine line) {
  final agent = line.arg(0).split('@').first;
  final model = line.arg(1);
  final short = model.startsWith('$agent-')
      ? model.substring(agent.length + 1)
      : model;
  return [agent, if (short.isNotEmpty) short].join(' ');
}

final _passed = RegExp(r'(\d+) passed|\+(\d+)');
final _failed = RegExp(r'(\d+) failed|(?<=\s)-(\d+)');

/// "8/10" from the many ways a test run says it; else its own line.
String _score(String line, {bool failed = false}) {
  int? count(RegExp r) {
    final m = r.firstMatch(line);
    return m == null ? null : int.parse(m.group(1) ?? m.group(2)!);
  }

  final good = count(_passed), bad = count(_failed) ?? 0;
  if (good == null && bad == 0) return line;
  final all = (good ?? 0) + bad;
  return failed ? '$bad/$all' : '${good ?? 0}/$all';
}

/// "34m57s"
String _took(int ms) {
  final s = ms ~/ 1000;
  if (s < 60) return '${s}s';
  final m = s ~/ 60;
  return m < 60 ? '${m}m${s % 60}s' : '${m ~/ 60}h${m % 60}m';
}

/// "212k"
String _tokens(String count) {
  final n = int.tryParse(count) ?? 0;
  if (n < 1000) return '$n';
  return n < 1000000
      ? '${(n / 1000).round()}k'
      : '${(n / 1000000).toStringAsFixed(1)}M';
}

/// Sentences from before the PC kept kinds.
LogTone _toneOf(String s) {
  if (RegExp('gagal|terblokir|tidak bisa').hasMatch(s)) return LogTone.bad;
  if (RegExp('bentrok|dikembalikan|menunggu').hasMatch(s)) return LogTone.warn;
  if (RegExp('lulus|digabung|disetujui').hasMatch(s)) return LogTone.good;
  return LogTone.plain;
}

/// What the owner did on the phone outside the board, as the PC notes it.
String _onPhone(InterfaceLanguage l, String s) {
  if (l == InterfaceLanguage.indonesian) return s;
  for (final (pattern, say) in _deeds) {
    final m = pattern.firstMatch(s);
    if (m == null) continue;
    final stage = m.groupCount == 0 ? '' : m.group(1)!;
    return say(stage == 'Alur' ? 'flow' : stage);
  }
  return s;
}

final _deeds = <(RegExp, String Function(String))>[
  (RegExp(r'^mulai voting AI (\S+)'), (s) => 'AI vote on the $s started'),
  (RegExp(r'^mulai review (\S+)'), (s) => '$s review started'),
  (RegExp(r'^setujui (\S+)'), (s) => '$s approved'),
  (RegExp(r'^minta revisi (\S+)'), (s) => 'changes asked for on the $s'),
  (RegExp(r'^tolak (\S+)'), (s) => '$s rejected'),
  (RegExp(r'^putuskan (\S+)'), (s) => '$s decided'),
  (RegExp(r'^lewati review (\S+)'), (s) => '$s review skipped'),
  (RegExp(r'^kirim revisi (\S+)'), (s) => 'changes on the $s sent to an agent'),
  (
    RegExp(r'^Review UI memakai desain (.+)'),
    (s) => 'UI review uses design $s',
  ),
  (
    RegExp('^minta agen membuat desain'),
    (_) => 'an agent asked to design the UI',
  ),
  (RegExp('^jalankan Issue Generator'), (_) => 'Issue Generator started'),
];
