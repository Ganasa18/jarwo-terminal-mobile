import 'package:jarwo_terminal_mobile/core/utils/json.dart';

enum DecisionKind { permission, answer, review }

/// Something the owner settled from this phone, for Activity.
class Decision {
  const Decision({
    required this.kind,
    required this.at,
    required this.subject,
    required this.value,
    this.who = '',
    this.tool = '',
  });

  Decision.fromJson(Json j)
    : kind = DecisionKind.values.byName(text(j, 'kind')),
      at = number(j, 'at'),
      subject = text(j, 'subject'),
      value = text(j, 'value'),
      who = text(j, 'who'),
      tool = text(j, 'tool');

  final DecisionKind kind;
  final int at;

  /// The command, the question, or the blueprint.
  final String subject;

  /// What was answered: the PC's word, or the text sent to the agent.
  final String value;

  /// The agent that asked; of a review, its stage.
  final String who;
  final String tool;

  Json toJson() => {
    'kind': kind.name,
    'at': at,
    'subject': subject,
    'value': value,
    'who': who,
    'tool': tool,
  };
}
