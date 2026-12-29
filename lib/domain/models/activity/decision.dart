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
    this.ref = '',
    this.root = '',
    this.session = '',
  });

  Decision.fromJson(Json j)
    : kind = DecisionKind.values.byName(text(j, 'kind')),
      at = number(j, 'at'),
      subject = text(j, 'subject'),
      value = text(j, 'value'),
      who = text(j, 'who'),
      tool = text(j, 'tool'),
      ref = text(j, 'ref'),
      root = text(j, 'root'),
      session = text(j, 'session');

  final DecisionKind kind;
  final int at;

  /// The command, the question, or the blueprint.
  final String subject;

  /// What was answered: the PC's word, or the text sent to the agent.
  final String value;

  /// The agent that asked; of a review, its stage.
  final String who;
  final String tool;

  /// The request it answered, and where that came from.
  final String ref, root, session;

  Json toJson() => {
    'kind': kind.name,
    'at': at,
    'subject': subject,
    'value': value,
    'who': who,
    'tool': tool,
    'ref': ref,
    'root': root,
    'session': session,
  };
}
