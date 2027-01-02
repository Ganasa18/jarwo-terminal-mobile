import 'package:jarwo_terminal_mobile/core/utils/json.dart';

/// How far the sample tasks are, as the PC reads it from its board: one road
/// per task.
List<Json> demoRoads(List<Json> cards, int now) => [
  for (final c in cards) _road(c, cards, now),
];

Json _road(Json c, List<Json> cards, int now) {
  final status = text(c, 'status', 'backlog');
  final reviewer = text(c, 'reviewer'), tester = text(c, 'tester');
  final at = switch (status) {
    'dikerjakan' || 'terblokir' => 1,
    'review' => 2,
    'qa' => 3,
    'selesai' => 4,
    _ => 0,
  };
  String state(int i) => i < at || at == 4
      ? 'done'
      : i > at
      ? 'later'
      : status == 'terblokir'
      ? 'stop'
      : 'now';
  // The step [here] of station [i] is the one now.
  List<Json> steps(int i, int here, List<Json> all) => [
    for (final (n, s) in all.indexed)
      {
        ...s,
        'state': i != at || n == here
            ? state(i)
            : n < here
            ? 'done'
            : 'later',
        if (i == at && n == here && status != 'terblokir')
          'since': now - 12 * 60000,
      },
  ];
  final waits = strings(c['deps']);
  return {
    'name': c['title'],
    'lead': c['id'],
    'cards': [c['id']],
    'round': 0,
    'after': [
      if (at == 0)
        for (final d in cards)
          if (waits.contains(d['id']) && d['status'] != 'selesai') d['title'],
    ],
    'stops': [
      {'key': 'queue', 'state': state(0)},
      {
        'key': 'work',
        'state': state(1),
        'steps': steps(1, 0, [
          {'kind': 'issue', 'id': c['id'], 'text': c['title']},
          {'kind': 'report'},
        ]),
      },
      {
        'key': 'review',
        'state': state(2),
        'steps': steps(2, 1, [
          {'kind': 'tests'},
          {'kind': 'check', 'by': reviewer.isEmpty && at == 2 ? 'owner' : 'ai'},
          {'kind': 'merge'},
        ]),
      },
      {
        'key': 'qa',
        'state': state(3),
        'maybe': at < 3,
        'steps': steps(3, tester.isEmpty ? 0 : 1, [
          {'kind': 'ready'},
          {'kind': 'try'},
        ]),
      },
      {'key': 'done', 'state': state(4)},
    ],
    'before': <Json>[],
  };
}
