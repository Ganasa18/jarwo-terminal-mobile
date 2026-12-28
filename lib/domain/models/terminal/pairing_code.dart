import 'dart:convert';

Uri validatePcUrl(String value) {
  final url = Uri.tryParse(value.trim());
  if (url == null ||
      url.host.isEmpty ||
      url.userInfo.isNotEmpty ||
      url.hasQuery ||
      url.hasFragment ||
      (url.scheme != 'wss' &&
          !(url.scheme == 'ws' &&
              const ['127.0.0.1', 'localhost', '::1'].contains(url.host)))) {
    throw const FormatException(
      'Gunakan alamat wss:// dari Remote HP di Buddy.',
    );
  }
  return url.replace(path: url.path.isEmpty ? '/' : url.path);
}

class PairingCode {
  const PairingCode._(this.url, this.code);
  final Uri url;
  final String code;

  factory PairingCode.parse(String url, String code) {
    if (!RegExp(r'^\d{8}$').hasMatch(code.trim())) {
      throw const FormatException('Kode harus berisi 8 digit.');
    }
    return PairingCode._(validatePcUrl(url), code.trim());
  }

  factory PairingCode.fromQr(String raw) {
    final data = jsonDecode(raw);
    if (data is! Map<String, dynamic> ||
        data['app'] != 'jarwo-terminal' ||
        data['url'] is! String ||
        data['code'] is! String) {
      throw const FormatException('QR bukan pairing Jarwo Terminal.');
    }
    return PairingCode.parse(data['url'] as String, data['code'] as String);
  }
}
