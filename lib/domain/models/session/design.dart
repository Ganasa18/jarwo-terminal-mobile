import 'package:jarwo_terminal_mobile/domain/models/session/chat.dart';
import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_models.dart';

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
    this.at = 0,
    required this.note,
    required this.screens,
  });

  factory DesignSet.fromJson(Json json) => DesignSet(
    id: text(json, 'id'),
    session: text(json, 'session'),
    title: text(json, 'title'),
    kind: text(json, 'kind', 'rancangan'),
    version: number(json, 'version') < 1 ? 1 : number(json, 'version'),
    at: number(json, 'at'),
    note: text(json, 'note'),
    screens: [
      for (final s in json['screens'] as List? ?? const [])
        if (s is Json) DesignScreen.fromJson(s),
    ].where((s) => s.images.isNotEmpty).toList(),
  );

  final String id, session, title, kind, note;
  final int version, at;
  final List<DesignScreen> screens;

  bool get isResult => kind == 'hasil';

  String get label => '${isResult ? 'Hasil' : 'Rancangan'} "$title" v$version';

  /// Desktop numbers proposals and results separately. Compare a proposal
  /// with its closest earlier revision, or a result with the last proposal
  /// shown before it. Never pair screens by their position in the list.
  (DesignSet, DesignImage)? comparison(
    Iterable<DesignSet> history,
    DesignScreen screen,
    String theme,
  ) {
    if (title.isEmpty ||
        screen.name.isEmpty ||
        screens.where((s) => s.name == screen.name).length != 1) {
      return null;
    }
    final current = screen.image(theme);
    (DesignSet, DesignImage)? best;
    for (final other in history) {
      if (other.id.isEmpty ||
          other.id == id ||
          other.title != title ||
          other.session != session ||
          other.kind != 'rancangan') {
        continue;
      }
      if (isResult) {
        if (other.at <= 0 || other.at >= at || other.at <= (best?.$1.at ?? 0)) {
          continue;
        }
      } else if (other.version >= version ||
          other.version <= (best?.$1.version ?? 0)) {
        continue;
      }
      final match = other.screens.where((s) => s.name == screen.name);
      if (match.length != 1) continue;
      final image = match.single.image(current.theme);
      if (image.theme == current.theme && image.path != current.path) {
        best = (other, image);
      }
    }
    return best;
  }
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

// Buddy's ids are `<millis>-<slug>`. Placeholders such as `[design:{id}]`
// in source a command printed are not a design.
final _designId = RegExp(r'\[design:([A-Za-z0-9][\w.-]*)\]');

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

/// A marked part of a design picture, as fractions (0–1) of its width and
/// height, so it means the same at any zoom or screen size.
class DesignRegion {
  const DesignRegion(this.left, this.top, this.width, this.height);
  final double left, top, width, height;

  /// How the agent finds the area: percentages, and pixels of the original
  /// picture when its size is known.
  String describe(DesignImage image) {
    String pct(double v) => '${(v * 100).round()}%';
    final where =
        'area kiri ${pct(left)}, atas ${pct(top)}, '
        'lebar ${pct(width)}, tinggi ${pct(height)}';
    if (image.width <= 0 || image.height <= 0) return where;
    int px(double v, int size) => (v * size).round();
    return '$where (piksel x ${px(left, image.width)}, '
        'y ${px(top, image.height)}, ${px(width, image.width)}×'
        '${px(height, image.height)} dari ${image.width}×${image.height})';
  }
}
