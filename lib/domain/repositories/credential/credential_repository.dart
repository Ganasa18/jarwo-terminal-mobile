import 'package:jarwo_terminal_mobile/domain/models/terminal/saved_pc.dart';

abstract interface class CredentialRepository {
  Future<SavedPc?> read();
  Future<void> save(SavedPc value);
  Future<void> clear();
}
