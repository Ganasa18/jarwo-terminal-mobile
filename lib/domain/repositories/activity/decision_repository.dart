import 'package:jarwo_terminal_mobile/domain/models/activity/decision.dart';

/// What the owner answered from this phone, newest first. Kept on the phone
/// only; the PC keeps no such list.
abstract interface class DecisionRepository {
  Future<List<Decision>> read();
  Future<void> write(List<Decision> decisions);
}
