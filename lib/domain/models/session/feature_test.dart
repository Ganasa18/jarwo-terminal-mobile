import 'dart:typed_data';

import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/l10n/interface_language.dart';

/// How one scenario of an automatic web test stands.
enum StepKind {
  pass,
  fail,
  blocked,
  inconclusive,
  timeout,
  cancelled,
  now,
  wait;

  static StepKind of(String name) =>
      values.where((k) => k.name == name).firstOrNull ?? wait;

  bool get done => this != now && this != wait;
}

class TestStep {
  TestStep.fromJson(Json j)
    : name = text(j, 'name'),
      kind = StepKind.of(text(j, 'kind')),
      detail = text(j, 'detail');

  final String name, detail;
  final StepKind kind;
}

/// Something a worker did: which element, never the value.
class TestAct {
  TestAct.fromJson(Json j)
    : kind = text(j, 'aksi'),
      // "Phone number *": the star says it is required, not its name.
      on = text(
        j['di'] is Json ? j['di'] as Json : const {},
        'name',
      ).replaceFirst(RegExp(r'\s*\*$'), '');

  final String kind, on;

  String say(InterfaceLanguage l) {
    // A button with only a picture may have no name.
    if (on.isEmpty &&
        const {'klik', 'isi', 'pilih', 'centang'}.contains(kind)) {
      return l.text('Mengerjakan halaman', 'Working on the page');
    }
    return switch (kind) {
      'klik' => l.text('Menekan $on', 'Pressing $on'),
      'isi' => l.text('Mengisi $on', 'Filling in $on'),
      'pilih' => l.text('Memilih di $on', 'Choosing in $on'),
      'centang' => l.text('Mencentang $on', 'Ticking $on'),
      'gulir' => l.text('Menggulir', 'Scrolling'),
      'kembali' => l.text('Kembali ke halaman tadi', 'Going back a page'),
      'tunggu' => l.text('Menunggu halaman', 'Waiting for the page'),
      'periksa' => l.text('Memeriksa hasilnya', 'Checking the result'),
      _ => l.text('Membuka halaman', 'Opening the page'),
    };
  }
}

/// What one worker sees now.
class TestScreen {
  TestScreen.fromJson(Json j)
    : worker = number(j, 'worker'),
      name = text(j, 'name'),
      file = text(j, 'file'),
      act = TestAct.fromJson(j['act'] is Json ? j['act'] as Json : const {}),
      trail = [
        for (final t in objects(j['trail']))
          (
            TestAct.fromJson(t['apa'] is Json ? t['apa'] as Json : const {}),
            number(t, 'at'),
          ),
      ];

  final int worker;
  final String name, file;
  final TestAct act;

  /// The last steps, oldest first, with milliseconds since the run began.
  final List<(TestAct, int)> trail;
}

class TestDefect {
  TestDefect.fromJson(Json j)
    : title = text(j, 'title'),
      expected = text(j, 'expected'),
      seen = text(j, 'seen'),
      again = j['again'] is bool ? j['again'] as bool : null;

  final String title, expected, seen;

  /// Walked once more on fresh data; null: not tried.
  final bool? again;
}

/// An automatic web test of a session (Buddy's `feature_tests_v1`).
class FeatureTest {
  FeatureTest.fromJson(Json j, DateTime received)
    : id = text(j, 'id'),
      session = text(j, 'session'),
      auto = j['auto'] != false,
      brief = j['brief'] == true,
      _passed = j['passed'] is num ? number(j, 'passed') : null,
      _failed = number(j, 'failed'),
      _total = number(j, 'total'),
      title = text(j, 'title'),
      state = text(j, 'state'),
      paused = j['paused'] == true,
      repeating = j['repeating'] == true,
      report = j['report'] == true,
      started = number(j, 'started'),
      ended = number(j, 'ended'),
      ahead = number(j, 'now') - received.millisecondsSinceEpoch,
      poster = text(j, 'poster'),
      video = text(j['video'] is Json ? j['video'] as Json : const {}, 'file'),
      steps = objects(j['steps']).map(TestStep.fromJson).toList(),
      screens = objects(j['screens']).map(TestScreen.fromJson).toList(),
      defects = objects(j['defects']).map(TestDefect.fromJson).toList();

  final String id, session, title, state, poster, video;

  /// Walked from a plan; otherwise a script or a test an agent did by hand.
  final bool auto;

  /// From the list of a workspace: how many passed, not which.
  final bool brief;

  /// Counted by the PC (`tests_list_v1`): of a script [steps] can be a part.
  final int? _passed;
  final int _failed, _total;
  final bool paused, repeating, report;

  /// Milliseconds on the PC's clock, and how far that is ahead of this phone's.
  final int started, ended, ahead;
  final List<TestStep> steps;
  final List<TestScreen> screens;
  final List<TestDefect> defects;

  bool get live => state == 'berjalan';

  /// Made, but its command has not begun.
  bool get waiting => state == 'menunggu';
  int get done => _passed != null && (brief || !auto)
      ? _passed + _failed
      : steps.where((s) => s.kind.done).length;
  int get passed =>
      _passed ?? steps.where((s) => s.kind == StepKind.pass).length;
  int get failed => _passed != null
      ? _failed
      : steps.where((s) => s.kind == StepKind.fail).length;
  int get total => _passed != null ? _total : steps.length;

  int seconds(DateTime now) {
    final end = ended > 0 ? ended : now.millisecondsSinceEpoch + ahead;
    return (end - started).clamp(0, 1 << 40) ~/ 1000;
  }

  String word(InterfaceLanguage l) => switch (state) {
    'menunggu' => l.text('menunggu', 'waiting'),
    'berjalan' =>
      paused ? l.text('dijeda', 'paused') : l.text('berjalan', 'running'),
    'lulus' => l.text('lulus', 'passed'),
    'gagal' => l.text('gagal', 'failed'),
    'kurang' => l.text('tidak lengkap', 'incomplete'),
    'dihentikan' => l.text('dihentikan', 'stopped'),
    _ => l.text('terputus', 'lost'),
  };
}

/// "4 detik", "1 menit 12 detik".
String duration(int seconds, InterfaceLanguage l) {
  final s = seconds % 60, m = seconds ~/ 60;
  final under = l.text('$s detik', s == 1 ? '1 second' : '$s seconds');
  if (m == 0) return under;
  final over = l.text('$m menit', m == 1 ? '1 minute' : '$m minutes');
  return s == 0 ? over : '$over $under';
}

/// 72 000 ms → "1.12".
String testClock(int ms) =>
    '${ms ~/ 60000}.${(ms ~/ 1000 % 60).toString().padLeft(2, '0')}';

/// Between two scenarios a worker has no picture for a moment: its last one
/// stays this long.
const screenGap = Duration(seconds: 4);

/// The screens to draw, given those drawn before with when each was last seen.
List<(TestScreen, DateTime)> holdScreens(
  List<(TestScreen, DateTime)> before,
  FeatureTest run,
  DateTime now,
) {
  if (!run.live) return const [];
  final live = [for (final s in run.screens) (s, now)];
  return [
    ...live,
    for (final (s, seen) in before)
      if (!run.repeating &&
          now.difference(seen) < screenGap &&
          !live.any((l) => l.$1.worker == s.worker))
        (s, seen),
  ]..sort((a, b) => a.$1.worker.compareTo(b.$1.worker));
}

/// Width by height of a JPEG, from its frame header; null for anything else.
double? jpegRatio(Uint8List b) {
  if (b.length < 4 || b[0] != 0xff || b[1] != 0xd8) return null;
  var i = 2;
  while (i + 9 < b.length && b[i] == 0xff) {
    final marker = b[i + 1];
    final frame =
        marker >= 0xc0 &&
        marker <= 0xcf &&
        !const {0xc4, 0xc8, 0xcc}.contains(marker);
    if (frame) {
      final height = b[i + 5] << 8 | b[i + 6], width = b[i + 7] << 8 | b[i + 8];
      return height == 0 || width == 0 ? null : width / height;
    }
    i += 2 + (b[i + 2] << 8 | b[i + 3]);
  }
  return null;
}

/// What the engine says in its own words (PC: domains/qa/auto, with the same
/// English in ui/src/shared/i18n/en/qa-auto.ts).
const _english = {
  'butuh "{0}" lulus dulu': 'not run, needs {0} to pass',
  'dihentikan pemilik': 'stopped by you',
  'waktu skenario habis': 'out of time',
  'login habis di tengah jalan: aplikasi menjawab 401 dan kembali ke halaman masuk':
      'the login ended midway: the app answered 401 and went back to its sign-in page',
  'masuk gagal: teks tanda berhasil tidak muncul':
      'signing in failed: the text that proves it did not show',
  'halaman meminta pemeriksaan yang hanya boleh dikerjakan orang':
      'the page asks for a check only a person may do',
  'batas tercapai: {0}': 'limit reached: {0}',
  'aplikasi menjawab {0} saat dibuka': 'the app answered {0} when opened',
  '{0} tidak terbuka: {1}': '{0} did not open: {1}',
  'tampil "{0}" setelah halaman dimuat ulang': 'shows "{0}" after a reload',
  'tidak tampil "{0}"': 'does not show "{0}"',
  'tampil "{0}"': 'shows "{0}"',
  '{0} menyimpan tepat 1 data': '{0} keeps exactly 1 record',
  '{0} menyimpan tepat {1} data': '{0} keeps exactly {1} records',
  '{0} menyimpan data yang sesuai': '{0} keeps the matching record',
  'kolom {0} ditolak dengan "{1}"': 'field {0} is refused with "{1}"',
  'kolom {0} ditolak': 'field {0} is refused',
  'kolom {0} berisi "{1}"': 'field {0} holds "{1}"',
  '{0} baris berisi "{1}"': '{0} rows with "{1}"',
  '{0} baris, seharusnya {1}': '{0} rows, expected {1}',
  '{0} baris': '{0} rows',
  'tanpa galat di browser dan jaringan': 'no browser or network errors',
  'semua muat di layar': 'everything fits the screen',
  'halaman tanpa galat dan muat di layar':
      'a page without errors that fits the screen',
  '{0} data tersimpan, seharusnya {1}': '{0} records kept, expected {1}',
  'tidak ada "{0}"; halaman "{1}"': 'no "{0}"; the page is "{1}"',
  'tidak ada "{0}"; halaman berkata: {1}': 'no "{0}"; the page says: {1}',
  'isinya "{0}"': 'it holds "{0}"',
  'isinya berbeda': 'its content differs',
  'tidak ditolak': 'not refused',
  'ditolak dengan pesan lain: {0}': 'refused with another message: {0}',
  'halaman melebar {0} px keluar layar ({1})':
      'the page runs {0} px off the screen ({1})',
  'berada di alamat {0}': 'is at {0}',
  'tidak berada di alamat {0}': 'is not at {0}',
  'kolom {0} tidak berisi "{1}"': 'field {0} does not hold "{1}"',
  'kolom {0} tidak ditolak': 'field {0} is not refused',
  '{0} aktif': '{0} is enabled',
  '{0} tidak aktif': '{0} is disabled',
  '{0} tidak menyimpan tepat 1 data': '{0} does not keep exactly 1 record',
  '{0} tidak menyimpan tepat {1} data': '{0} does not keep exactly {1} records',
  '{0} tidak menyimpan data yang sesuai': '{0} does not keep the record',
  '{0} data tersimpan': '{0} records kept',
  '1 data tersimpan': '1 record kept',
  '1 data tersimpan, seharusnya {0}': '1 record kept, expected {0}',
  '1 baris, seharusnya {0}': '1 row, expected {0}',
  '{0} → {1}, seharusnya {2}': '{0} → {1}, expected {2}',
  'ada "{0}"': 'shows "{0}"',
  'tidak ada "{0}"; halaman {1}': 'no "{0}"; the page is {1}',
  'alamat {0}': 'at {0}',
  'aktif': 'enabled',
  'nonaktif': 'disabled',
  'ditolak: {0}': 'refused: {0}',
  'tidak ada permintaan {0}': 'no request {0}',
  'tulisan terpotong: {0}': 'text cut off: {0}',
  'halaman melebar {0} px keluar layar': 'the page runs {0} px off the screen',
  'kolom "{0}" tidak ada di halaman': 'no field "{0}" on the page',
  '{0} tidak punya {1}': '{0} has no {1}',
  '{0}: bentuk jawaban tidak dikenal': '{0}: an answer of an unknown shape',
  'halaman tidak terbaca': 'the page could not be read',
  'halaman browser berhenti bekerja': 'the browser page stopped working',
  'batas tercapai: jumlah langkah': 'limit reached: number of steps',
  'batas tercapai: aksi gagal beruntun':
      'limit reached: actions failing in a row',
  'batas tercapai: percobaan jalan lain': 'limit reached: tries at another way',
  'butuh perencana: {0}': 'needs the agent: {0}',
  'butuh perencana: menurut model tidak ada yang cocok. Yang ada di halaman: {0}':
      'needs the agent: the model sees nothing that fits. On the page: {0}',
  'butuh perencana: data belum pasti kolomnya. Yang ada di halaman: {0}':
      'needs the agent: not sure which field takes the data. On the page: {0}',
  'butuh perencana: tidak ada yang bisa diklik. Yang ada di halaman: {0}':
      'needs the agent: nothing to click. On the page: {0}',
  'butuh perencana: beberapa jalan sama mungkin. Yang ada di halaman: {0}':
      'needs the agent: several ways are as likely. On the page: {0}',
  'butuh perencana: pilihan sudah tidak ada. Yang ada di halaman: {0}':
      'needs the agent: the choice is gone. On the page: {0}',
  'butuh perencana: pilihan tidak ada. Yang ada di halaman: {0}':
      'needs the agent: the choice is gone. On the page: {0}',
  'butuh perencana: model ragu. Yang ada di halaman: {0}':
      'needs the agent: the model is not sure. On the page: {0}',
  'butuh perencana: tidak ada jalan yang meyakinkan. Yang ada di halaman: {0}':
      'needs the agent: no convincing way. On the page: {0}',
};

/// The most words first: "{0} data tersimpan, seharusnya {1}" before
/// "{0} data tersimpan".
final _patterns = [
  for (final MapEntry(:key, :value)
      in _english.entries.toList()
        ..sort((a, b) => _words(b.key).compareTo(_words(a.key))))
    (
      RegExp(
        '^${key.split(RegExp(r'\{\d\}')).map(RegExp.escape).join('(.+?)')}\$',
        dotAll: true,
      ),
      value,
    ),
];

int _words(String key) => key.replaceAll(RegExp(r'\{\d\}'), '').length;
final _needs = RegExp('^butuh "(.+?)" lulus dulu\$', dotAll: true);

/// "tidak bisa dibuktikan: <title of the check>: <what was seen>".
final _unproven = RegExp(r'^tidak bisa dibuktikan: .*?: (?=\S)', dotAll: true);

/// A sentence of the engine for the owner; one it does not know stays as it is.
String engineSays(String sentence, InterfaceLanguage l) {
  final said = sentence.replaceFirst(_unproven, '');
  if (l == InterfaceLanguage.indonesian) {
    final needs = _needs.firstMatch(said);
    return needs == null ? said : 'tidak dijalankan, butuh ${needs[1]} lulus';
  }
  for (final (pattern, english) in _patterns) {
    final m = pattern.firstMatch(said);
    if (m == null) continue;
    return english.replaceAllMapped(
      RegExp(r'\{(\d)\}'),
      (n) => m[int.parse(n[1]!) + 1]!,
    );
  }
  return said;
}
