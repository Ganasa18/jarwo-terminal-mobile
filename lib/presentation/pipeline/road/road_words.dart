import 'package:flutter/material.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/road.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';

/// The PC sends kinds; here they become words in the language of the phone.

(IconData, String) stopLook(InterfaceLanguage l, String key) => switch (key) {
  'queue' => (Icons.inbox_outlined, l.text('Antre', 'Queue')),
  'work' => (Icons.code_rounded, l.text('Dikerjakan', 'In progress')),
  'review' => (Icons.visibility_outlined, l.text('Tinjau', 'Review')),
  'qa' => (Icons.science_outlined, 'QA'),
  'done' => (Icons.flag_outlined, l.text('Selesai', 'Done')),
  _ => (Icons.circle_outlined, key),
};

String stopName(InterfaceLanguage l, String key) => stopLook(l, key).$2;

String stepsText(InterfaceLanguage l, int n) =>
    l.text('$n langkah', n == 1 ? '1 step' : '$n steps');

/// The line under a station: nothing about the steps inside but their number.
String stopText(InterfaceLanguage l, Road road, RoadStop stop) {
  final n = stop.steps.length;
  return switch (stop.state) {
    RoadState.done when n == 0 =>
      stop.key == 'done'
          ? l.text('Hasil akhir', 'The end result')
          : l.text('Lewat', 'Passed'),
    RoadState.done => l.text('$n langkah selesai', '${stepsText(l, n)} done'),
    RoadState.now when n == 0 => _waits(l, road),
    RoadState.now => l.text(
      'Langkah ${stop.at} dari $n',
      'Step ${stop.at} of $n',
    ),
    RoadState.stop => l.text(
      'Berhenti di langkah ${stop.at} dari $n',
      'Stopped at step ${stop.at} of $n',
    ),
    RoadState.later when n == 0 =>
      stop.key == 'done'
          ? l.text('Hasil akhir', 'The end result')
          : l.text('Nanti', 'Later'),
    RoadState.later when stop.maybe => l.text('Bila perlu', 'If needed'),
    RoadState.later => stepsText(l, n),
  };
}

String _waits(InterfaceLanguage l, Road road) => road.after.isEmpty
    ? l.text('Menunggu giliran', 'Waiting for its turn')
    : l.text('Menunggu tugas lain', 'Waiting for another task');

/// Where the whole road stands, in one line.
String roadText(InterfaceLanguage l, Road road) {
  if (road.finished) return l.text('Selesai', 'Done');
  final stop = road.here, n = stop.steps.length;
  final name = stop.key == 'work' && road.round > 0
      ? roundName(l, road.round)
      : stopName(l, stop.key);
  if (n == 0) return '$name, ${_lower(_waits(l, road))}';
  final step = l.text('langkah ${stop.at} dari $n', 'step ${stop.at} of $n');
  return stop.state == RoadState.stop
      ? l.text('Berhenti di $name, $step', 'Stopped in $name, $step')
      : '$name, $step';
}

String _lower(String s) => s[0].toLowerCase() + s.substring(1);

/// How far it is to the next station; empty when there is none, or it stopped.
String leftText(InterfaceLanguage l, Road road) {
  final next = road.next, stop = road.here;
  final n = stop.steps.length - stop.done;
  if (next == null || stop.state != RoadState.now || n < 1) return '';
  final to = stopName(l, next.key);
  return l.text(
    '$n langkah lagi ke $to',
    n == 1 ? '1 more step to $to' : '$n more steps to $to',
  );
}

String roundName(InterfaceLanguage l, int round) => round == 0
    ? l.text('Hasil awal', 'First result')
    : l.text('Revisi $round', 'Revision $round');

String roundText(InterfaceLanguage l, RoadRound r) => [
  stepsText(l, r.steps.length),
  if (r.met != null && r.of > 0)
    l.text('${r.met} dari ${r.of} kriteria', '${r.met} of ${r.of} criteria'),
].join(', ');

String mergedText(InterfaceLanguage l, int n) =>
    l.text('Gabungan $n issue', '$n issues merged');

String stepName(InterfaceLanguage l, RoadStep s) => switch (s.kind) {
  'issue' || 'ask' => s.title,
  'report' => l.text('Laporan hasil', 'Report of the result'),
  'tests' => l.text('Tes', 'Tests'),
  'check' when s.by == 'owner' => l.text('Kamu memeriksa', 'You check it'),
  'check' => l.text('Reviewer memeriksa', 'The reviewer checks it'),
  'pick' => l.text('Versi terbaik dipilih', 'The best version is picked'),
  'merge' => l.text('Digabung ke aplikasi', 'Merged into the app'),
  'ready' => l.text('Menyiapkan aplikasi', 'Getting the app ready'),
  'try' => l.text('Dicoba di aplikasi', 'Tried in the app'),
  _ => s.kind,
};

/// The line under a step: who asked for it, how it stands, for how long.
String stepText(InterfaceLanguage l, RoadStep s) {
  final asked = s.kind != 'ask' ? '' : askedBy(l, s.by);
  final state = switch (s.state) {
    RoadState.done when s.kind == 'issue' => l.text('Selesai', 'Done'),
    RoadState.stop => l.text('Berhenti di sini', 'Stopped here'),
    RoadState.now => switch (s.kind) {
      'check' when s.by == 'owner' => l.text('Menunggu kamu', 'Waits for you'),
      'check' when s.since == 0 => l.text(
        'Menunggu reviewer',
        'Waiting for a reviewer',
      ),
      'check' when s.of > 1 => l.text(
        'Membandingkan ${s.of} versi',
        'Comparing ${s.of} versions',
      ),
      'tests' => l.text('Sedang berjalan', 'Running'),
      'ready' when s.since == 0 => l.text('Menunggu QA', 'Waiting for QA'),
      'issue' || 'ask' => l.text('Sedang dikerjakan', 'Being worked on'),
      _ => l.text('Sekarang', 'Now'),
    },
    _ => '',
  };
  final time = switch (s.state) {
    RoadState.done => lasted(l, s.took),
    RoadState.now when s.kind != 'check' || s.by != 'owner' => lasted(
      l,
      s.since == 0 ? 0 : DateTime.now().millisecondsSinceEpoch - s.since,
    ),
    _ => '',
  };
  return [asked, state, time]
      .where((v) => v.isNotEmpty)
      .indexed
      .map((v) => v.$1 == 0 ? v.$2 : _lower(v.$2))
      .join(', ');
}

String askedBy(InterfaceLanguage l, String by) => switch (by) {
  'owner' => l.text('Diminta kamu', 'Asked by you'),
  'qa' => l.text('Dari QA', 'From QA'),
  _ => l.text('Dari reviewer', 'From the reviewer'),
};

/// "18 menit", "1 jam 5 menit"; nothing for less than a minute.
String lasted(InterfaceLanguage l, int ms) {
  final minutes = ms ~/ 60000;
  if (minutes < 1) return '';
  final m = minutes % 60, h = minutes ~/ 60;
  final under = l.text('$m menit', '$m min');
  if (h == 0) return under;
  final over = l.text('$h jam', '$h h');
  return m == 0 ? over : '$over $under';
}
