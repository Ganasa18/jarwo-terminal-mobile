class SavedPc {
  const SavedPc({required this.url, required this.token});
  final String url, token;
}

abstract interface class CredentialStore {
  Future<SavedPc?> read();
  Future<void> save(SavedPc value);
  Future<void> clear();
}

/// Keeps a delayed token write from overtaking a later forget/pair action.
class SerialCredentialStore implements CredentialStore {
  SerialCredentialStore(this._store);
  final CredentialStore _store;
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
