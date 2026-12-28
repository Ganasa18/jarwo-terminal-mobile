

/// A change sent to the PC whose result never came back (timeout or a
/// dropped connection). It is checked by its operation id, never resent.
class UncertainAction {
  const UncertainAction({
    required this.operationId,
    required this.label,
    required this.blueprint,
    required this.sentMs,
  });
  final String operationId, label, blueprint;
  final int sentMs;
}
