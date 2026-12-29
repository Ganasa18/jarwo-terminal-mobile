import 'package:jarwo_terminal_mobile/core/utils/json.dart';

/// One thing that happened in a blueprint (`pipeline_log`, contract
/// docs/mobile/work-log.md on the PC): a kind with its values, so the phone
/// says it in its own language.
class LogLine {
  LogLine.fromJson(Json j)
    : at = number(j, 'at'),
      id = text(j, 'id'),
      what = text(j, 'what'),
      args = List.unmodifiable(
        (j['args'] is List ? j['args'] as List : const <Object>[])
            .whereType<String>(),
      ),
      phone = j['phone'] == true;

  /// Epoch milliseconds; 0 when the PC kept no date yet.
  final int at;

  /// The task; empty when it is about the whole blueprint.
  final String id;
  final String what;
  final List<String> args;

  /// The owner did it on a phone.
  final bool phone;

  String arg(int i) => i < args.length ? args[i] : '';
}

/// What happened in one blueprint, oldest first.
class BoardLog {
  const BoardLog(this.root, this.name, this.lines);
  BoardLog.fromJson(this.root, Json j)
    : name = text(j, 'name'),
      lines = List.unmodifiable(objects(j['lines']).map(LogLine.fromJson));
  final String root, name;
  final List<LogLine> lines;
}

/// One task alone, with what its agents ran.
class CardLog {
  CardLog.fromJson(Json j)
    : id = text(j, 'id'),
      title = text(j, 'title'),
      lines = List.unmodifiable(objects(j['lines']).map(LogLine.fromJson));
  final String id, title;
  final List<LogLine> lines;
}

/// How the agents are set up on the PC. The phone shows it and changes
/// nothing of it.
class AgentSetup {
  AgentSetup.fromJson(Json j)
    : mode = text(j, 'mode'),
      workers = number(j, 'workers'),
      reviewers = number(j, 'reviewers');

  /// manual · semi · dark
  final String mode;
  final int workers, reviewers;
}
