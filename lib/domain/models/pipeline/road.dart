import 'package:jarwo_terminal_mobile/core/utils/json.dart';

/// How a station or a step stands. [stop]: it stopped here and waits for the
/// owner.
enum RoadState {
  done,
  now,
  stop,
  later;

  static RoadState of(Json j) => switch (j['state']) {
    'done' => done,
    'now' => now,
    'stop' => stop,
    _ => later,
  };

  bool get here => this == now || this == stop;
}

/// One thing that is done inside a station.
class RoadStep {
  RoadStep.fromJson(Json j)
    : kind = text(j, 'kind'),
      id = text(j, 'id'),
      title = text(j, 'text'),
      by = text(j, 'by'),
      state = RoadState.of(j),
      took = number(j, 'ms'),
      since = number(j, 'since'),
      of = number(j, 'of');

  /// issue · ask · report · tests · check · pick · merge · ready · try
  final String kind;
  final String id, title;

  /// Who asked for it: owner · reviewer · qa; for a check: ai · owner.
  final String by;
  final RoadState state;

  /// Milliseconds it took, and when the one now began; 0 when unknown.
  final int took, since;

  /// Versions a check compares.
  final int of;
}

class RoadStop {
  RoadStop.fromJson(Json j)
    : key = text(j, 'key'),
      state = RoadState.of(j),
      maybe = j['maybe'] == true,
      steps = _steps(j);

  /// queue · work · review · qa · done
  final String key;
  final RoadState state;

  /// Only if the change needs it.
  final bool maybe;
  final List<RoadStep> steps;

  int get done => steps.where((s) => s.state == RoadState.done).length;

  /// The step it is at, from 1.
  int get at => (done + 1).clamp(1, steps.isEmpty ? 1 : steps.length);
}

/// An earlier round of the work: the first result, or a revision.
class RoadRound {
  RoadRound.fromJson(Json j)
    : round = number(j, 'round'),
      met = j['met'] is num ? number(j, 'met') : null,
      of = number(j, 'of'),
      steps = _steps(j);
  final int round;

  /// Criteria it met; null when nobody counted.
  final int? met;
  final int of;
  final List<RoadStep> steps;
}

/// How far a card of the board is (`pipeline_road_v1`). Issues worked as one
/// package are one road. The PC only reads this from its board.
class Road {
  Road.fromJson(Json j)
    : name = text(j, 'name'),
      lead = text(j, 'lead'),
      cards = strings(j['cards']),
      round = number(j, 'round'),
      after = strings(j['after']),
      stops = List.unmodifiable(objects(j['stops']).map(RoadStop.fromJson)),
      before = List.unmodifiable(objects(j['before']).map(RoadRound.fromJson));

  /// The package, or the title of its one issue.
  final String name;

  /// The issue that says how it stands, and every issue in it.
  final String lead;
  final List<String> cards;

  /// The revision it is at; 0 is the first result.
  final int round;

  /// What it waits for, by name.
  final List<String> after;
  final List<RoadStop> stops;
  final List<RoadRound> before;

  bool get merged => cards.length > 1;

  /// Where it is now: the station with work in it, or the last one.
  int get at {
    final i = stops.indexWhere((s) => s.state.here);
    return i < 0 ? stops.length - 1 : i;
  }

  RoadStop get here => stops[at];
  bool get finished => stops.every((s) => s.state == RoadState.done);
  RoadStop? stop(String key) => stops.where((s) => s.key == key).firstOrNull;

  /// The station after this one that always comes.
  RoadStop? get next => stops.skip(at + 1).where((s) => !s.maybe).firstOrNull;
}

List<RoadStep> _steps(Json j) =>
    List.unmodifiable(objects(j['steps']).map(RoadStep.fromJson));

/// What a revision asked of an issue, after the generator wrote it.
class CardAsk {
  CardAsk.fromJson(Json j)
    : round = number(j, 'round'),
      by = text(j, 'by'),
      words = text(j, 'text'),
      replaces = [
        if (j['replaces'] case final List<dynamic> list)
          for (final n in list.whereType<num>()) n.toInt(),
      ];
  final int round;

  /// owner · reviewer · qa
  final String by;
  final String words;

  /// Positions of the criteria it takes the place of.
  final List<int> replaces;

  bool get mine => by == 'owner';
}
