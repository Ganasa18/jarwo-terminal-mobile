import 'chat.dart';
import 'models.dart';

/// One picture of a screen, in one colour scheme, as a PNG on the PC.
class DesignImage {
  const DesignImage(this.theme, this.path, this.width, this.height);

  factory DesignImage.fromJson(Json json) => DesignImage(
    text(json, 'theme', 'gelap'),
    text(json, 'path'),
    number(json, 'width'),
    number(json, 'height'),
  );

  final String theme, path;
  final int width, height;
}

class DesignScreen {
  const DesignScreen(this.name, this.images);

  factory DesignScreen.fromJson(Json json) => DesignScreen(
    text(json, 'name'),
    [
      for (final i in json['images'] as List? ?? const [])
        if (i is Json) DesignImage.fromJson(i),
    ].where((i) => i.path.isNotEmpty).toList(),
  );

  final String name;
  final List<DesignImage> images;

  /// The picture in [theme] when there is one, else the first.
  DesignImage image(String theme) =>
      images.firstWhere((i) => i.theme == theme, orElse: () => images.first);
}

/// A set of screens an agent showed with `tampilkan_desain` (Buddy
/// design_review.rs): a mockup before building, or the built result.
class DesignSet {
  const DesignSet({
    required this.id,
    required this.session,
    required this.title,
    required this.kind,
    required this.version,
    required this.note,
    required this.screens,
  });

  factory DesignSet.fromJson(Json json) => DesignSet(
    id: text(json, 'id'),
    session: text(json, 'session'),
    title: text(json, 'title'),
    kind: text(json, 'kind', 'rancangan'),
    version: number(json, 'version') < 1 ? 1 : number(json, 'version'),
    note: text(json, 'note'),
    screens: [
      for (final s in json['screens'] as List? ?? const [])
        if (s is Json) DesignScreen.fromJson(s),
    ].where((s) => s.images.isNotEmpty).toList(),
  );

  final String id, session, title, kind, note;
  final int version;
  final List<DesignScreen> screens;

  bool get isResult => kind == 'hasil';

  String get label => '${isResult ? 'Hasil' : 'Rancangan'} "$title" v$version';
}

/// The design tool, whatever prefix the CLI gives MCP tools
/// (`mcp__jarwo-desain__tampilkan_desain`, `jarwo-desain.tampilkan_desain`),
/// or called from a script: Codex's code mode runs
/// `await tools.mcp__jarwo_desain__tampilkan_desain(…)` inside its exec tool.
bool isDesignTool(ChatItem item) =>
    item.kind == ChatKind.tool &&
    (item.name.contains('tampilkan_desain') ||
        item.text.contains('tampilkan_desain') &&
            _designId.hasMatch(item.result));

final _designId = RegExp(r'\[design:([^\]\s]+)\]');

/// The set a design tool call showed, named in its result.
String designIdOf(ChatItem item) =>
    _designId.firstMatch(item.result)?.group(1) ?? '';

/// Design calls the owner already answered: a message of theirs follows.
Set<String> answeredDesigns(List<ChatItem> items) {
  final answered = <String>{};
  final open = <String>[];
  for (final item in items) {
    if (isDesignTool(item)) {
      final id = designIdOf(item);
      if (id.isNotEmpty) open.add(id);
    } else if (item.kind == ChatKind.user) {
      answered.addAll(open);
      open.clear();
    }
  }
  return answered;
}
