import 'package:jarwo_terminal_mobile/core/utils/json.dart';

class Workspace {
  Workspace.fromJson(Json j)
    : name = text(j, 'name'),
      path = text(j, 'path'),
      branch = text(j, 'branch');
  final String name, path, branch;
}
