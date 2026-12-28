import 'package:jarwo_terminal_mobile/domain/models/terminal/saved_pc.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';

/// Keeps a delayed token write from overtaking a later forget/pair action.
class SerialCredentialRepository implements CredentialRepository {
  SerialCredentialRepository(this._store);
  final CredentialRepository _store;
  Future<void> _tail = Future.value();

  Future<T> _run<T>(Future<T> Function() action) {
    final result = _tail.then((_) => action());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  @override
  Future<SavedPc?> read() => _run(_store.read);
  @override
  Future<void> save(SavedPc value) => _run(() => _store.save(value));
  @override
  Future<void> clear() => _run(_store.clear);
}
