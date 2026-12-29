import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/pipeline/work_log.dart';

/// The log of the demo's running blueprint: a morning of work, then what the
/// owner does in the demo.
class DemoLog {
  DemoLog(int now) {
    var at = now - const Duration(hours: 5, minutes: 40).inMilliseconds;
    void add(
      int minutes,
      String id,
      String what, [
      List<String> args = const [],
    ]) {
      at += minutes * 60000;
      _lines.add({'at': at, 'id': id, 'what': what, 'args': args});
    }

    add(0, '', 'started', ['2']);
    add(0, 'BIL-12', 'run', ['claude', 'claude-sonnet-5-5', 'P1']);
    add(31, 'BIL-12', 'returned', ['1', '2']);
    add(22, 'BIL-12', 'conflict', [
      'dev/billing-v2',
      'invoice.dart, report.dart',
    ]);
    add(9, 'BIL-12', 'done');
    add(0, 'BIL-12', 'review_run', ['codex', '', '']);
    add(4, 'BIL-12', 'passed', ['selesai']);
    add(0, 'BIL-12', 'merged', ['issue/BIL-12', 'dev/billing-v2']);
    add(1, 'BIL-12', 'folder_gone', ['issue/BIL-12']);
    add(12, 'BIL-17', 'run', ['claude', 'claude-sonnet-5-5', 'P1']);
    add(19, 'BIL-17', 'blocked', ['Butuh tabel retry dari BIL-14.']);
    add(30, 'BIL-14', 'run', ['codex', 'gpt-5.5-codex', 'P1']);
    add(6, 'BIL-15', 'run', ['claude', 'claude-sonnet-5-5', 'P2']);
    add(40, 'BIL-13', 'done', ['owner']);
  }

  final _lines = <Json>[];

  void add(int at, String id, String what, [List<String> args = const []]) =>
      _lines.add({
        'at': at,
        'id': id,
        'what': what,
        'args': args,
        'phone': true,
      });

  List<BoardLog> all(String root, String name) => [
    BoardLog.fromJson(root, {'name': name, 'lines': _lines}),
  ];

  /// One task, with what its agents ran where the demo knows it.
  CardLog card(String id, String title) {
    final own = [
      for (final l in _lines)
        if (l['id'] == id) l,
    ];
    final start = own.isEmpty ? 0 : own.first['at'] as int;
    Json ran(int seconds, String what, List<String> args) => {
      'at': start + seconds * 1000,
      'id': id,
      'what': what,
      'args': args,
    };
    final behind = own.isEmpty || !own.any((l) => l['what'] == 'run')
        ? const <Json>[]
        : [
            ran(218, 'cmd', ['rg "revision" lib']),
            ran(680, 'edit', ['lib/report/revision.dart', '84', '12']),
            ran(1231, 'cmd', ['flutter test test/report']),
            ran(1335, 'tests_bad', ['00:21 +8 -2: Some tests failed.']),
            ran(1663, 'cmd', ['flutter test test/report']),
            ran(1709, 'tests_ok', ['00:19 +10: All tests passed!']),
            if (own.any((l) => l['what'] == 'passed')) ...[
              ran(3719, 'used', ['worker', '3719000', '212400']),
              ran(3958, 'used', ['review', '238000', '41200']),
            ],
          ];
    // A sort keeps equal times in their order only when it is told to.
    final lines = [...own, ...behind].indexed.toList()
      ..sort((a, b) {
        final at = (a.$2['at'] as int).compareTo(b.$2['at'] as int);
        return at != 0 ? at : a.$1.compareTo(b.$1);
      });
    return CardLog.fromJson({
      'id': id,
      'title': title,
      'lines': [for (final l in lines) l.$2],
    });
  }
}
