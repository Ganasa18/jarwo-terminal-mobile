import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/pairing_code.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';
export 'package:jarwo_terminal_mobile/domain/repositories/credential/credential_repository.dart';

class SecureCredentialStore implements CredentialStore {
  const SecureCredentialStore();
  static const _storage = FlutterSecureStorage();
  static const _key = 'jarwo_terminal.pc.v1';
  @override
  Future<SavedPc?> read() async {
    final raw = await _storage.read(key: _key);
    if (raw == null) return null;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      return SavedPc(
        url: validatePcUrl(j['url'] as String).toString(),
        token: j['token'] as String,
      );
    } on Object {
      await clear();
      return null;
    }
  }

  @override
  Future<void> save(SavedPc value) => _storage.write(
    key: _key,
    value: jsonEncode({'url': value.url, 'token': value.token}),
  );
  @override
  Future<void> clear() => _storage.delete(key: _key);
}
