import 'package:jarwo_terminal_mobile/core/utils/json.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/workspace.dart';

/// A folder on the PC: a workspace or a folder inside one.
class PcFolder {
  const PcFolder(this.name, this.path, {this.parent = '', this.branch = ''});

  PcFolder.fromJson(Json j)
    : name = text(j, 'name'),
      path = text(j, 'path'),
      parent = text(j, 'parent'),
      branch = text(j, 'branch');

  final String name, path, parent, branch;
}

/// The workspaces once each: Buddy may list one folder twice.
List<PcFolder> workspaceFolders(List<Workspace> workspaces) {
  final seen = <String>{};
  return [
    for (final w in workspaces)
      if (seen.add(w.path.toLowerCase().replaceAll(RegExp(r'[\\/]+$'), '')))
        PcFolder(w.name, w.path, branch: w.branch),
  ];
}
