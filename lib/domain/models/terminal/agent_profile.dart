import 'package:jarwo_terminal_mobile/core/utils/json.dart';

class AgentProfile {
  AgentProfile.fromJson(Json j)
    : id = text(j, 'id'),
      name = text(j, 'name'),
      short = text(j, 'short', '>_'),
      color = text(j, 'color', '#899cac'),
      version = text(j, 'version'),
      runtime = text(j, 'runtime'),
      nvm = j['nvm'] == true,
      enabled = j['enabled'] == true,
      found = j['found'] == true,
      login = j['login'] is Json
          ? Map.unmodifiable(j['login'] as Json)
          : const {};
  final String id, name, short, color, version, runtime;
  final bool nvm, enabled, found;
  final Json login;
}
