import 'dart:convert';

import 'models.dart';

/// One row of the conversation view, from the CLI's transcript (Buddy
/// `transcript`) or, without one, read off the terminal screen.
enum ChatKind { user, agent, tool }

class ChatItem {
  ChatItem(this.kind, this.text, {this.name = '', this.result = ''});

  final ChatKind kind;
  String text;

  /// Tool name as the CLI calls it (`Bash`, `read`, `shell`…); tools only.
  final String name;
  String result;

  /// Paths of images the phone attached to this user message.
  List<String> get images => attachedImages(text);

  /// The user's words without the attachment lines the phone added.
  String get words => text.replaceAll(_attachmentLine, '').trim();
}

const attachmentPrefix = 'Gambar terlampir dari HP: ';
final _attachmentLine = RegExp(
  r'^Gambar terlampir dari HP: "[^"\n]*"\s*$',
  multiLine: true,
);
final _attachmentPath = RegExp(
  r'^Gambar terlampir dari HP: "([^"\n]*)"',
  multiLine: true,
);

List<String> attachedImages(String text) => [
  for (final m in _attachmentPath.allMatches(text)) m[1]!,
];

String attachmentText(String path) => '$attachmentPrefix"$path"';

/// Markers a CLI writes into its transcript for its own use.
final _cliMarker = RegExp(
  r'^<(turn_aborted|local-command-stdout|command-name)>',
);

List<ChatItem> transcriptItems(Json frame) => [
  for (final item in objects(frame['items']))
    if (!_cliMarker.hasMatch(text(item, 'text')))
      switch (text(item, 'k')) {
        'user' => ChatItem(ChatKind.user, text(item, 'text')),
        'tool' => ChatItem(
          ChatKind.tool,
          text(item, 'text'),
          name: text(item, 'name'),
          result: text(item, 'result'),
        ),
        _ => ChatItem(ChatKind.agent, text(item, 'text')),
      },
];

/// What a tool step does, in one line: verb, target and its kind of icon.
class ToolSummary {
  const ToolSummary(this.kind, this.verb, this.target);

  /// read · edit · search · run · web · plan · other
  final String kind;
  final String verb, target;

  String get line => target.isEmpty ? verb : '$verb $target';

  String get indonesianVerb => switch (verb) {
    'Waited for output' => 'Menunggu output',
    'Ran' => 'Menjalankan',
    'Edited' => 'Mengedit',
    'Wrote' => 'Menulis',
    'Read' => 'Membaca',
    'Searched' => 'Mencari',
    'Fetched' => 'Mengambil',
    'Updated plan' => 'Memperbarui rencana',
    'Tool' => 'Alat',
    _ => verb,
  };
}

ToolSummary summarizeTool(String name, String input) {
  Json args = const {};
  try {
    final value = jsonDecode(input);
    if (value is Json) args = value;
  } on FormatException {
    // Codex apply_patch and raw shell input are plain text.
  }
  String arg(List<String> keys) {
    for (final key in keys) {
      final value = args[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
      if (value is List && value.isNotEmpty) return value.join(' ');
    }
    return '';
  }

  final lower = name.toLowerCase();
  if (lower == 'wait' || lower == 'write_stdin') {
    return const ToolSummary('wait', 'Waited for output', '');
  }
  if (lower == 'exec' && args.isEmpty) {
    // Codex code mode: `tools.exec_command({cmd:"…"})` inside a script.
    final cmd = RegExp(r'cmd:\s*"((?:[^"\\]|\\.)*)"').firstMatch(input)?[1];
    return ToolSummary(
      'run',
      'Ran',
      _oneLine(cmd?.replaceAll(r'\\', r'\') ?? input),
    );
  }
  final path = _shortPath(
    arg(['file_path', 'filePath', 'path', 'notebook_path', 'file']),
  );
  final command = arg(['command', 'cmd']);
  if (lower == 'apply_patch' || input.contains('*** Begin Patch')) {
    final file = RegExp(
      r'\*\*\* (?:Update|Add|Delete) File: (.+)',
    ).firstMatch(input);
    return ToolSummary('edit', 'Edited', _shortPath(file?[1]?.trim() ?? ''));
  }
  if (const ['read', 'view', 'cat', 'notebookread'].contains(lower)) {
    return ToolSummary('read', 'Read', path);
  }
  if (const [
    'edit',
    'multiedit',
    'write',
    'create',
    'notebookedit',
    'str_replace',
  ].contains(lower)) {
    return ToolSummary(
      'edit',
      lower == 'write' || lower == 'create' ? 'Wrote' : 'Edited',
      path,
    );
  }
  if (const ['grep', 'glob', 'search', 'find', 'ls', 'list'].contains(lower)) {
    return ToolSummary('search', 'Searched', arg(['pattern', 'query', 'path']));
  }
  if (const ['webfetch', 'websearch', 'web_search', 'fetch'].contains(lower)) {
    return ToolSummary(
      'web',
      lower.contains('search') ? 'Searched web' : 'Fetched',
      arg(['query', 'url']),
    );
  }
  if (const ['todowrite', 'update_plan', 'todo'].contains(lower)) {
    return const ToolSummary('plan', 'Updated plan', '');
  }
  if (command.isNotEmpty ||
      const [
        'bash',
        'shell',
        'powershell',
        'exec_command',
        'local_shell',
        'run',
      ].contains(lower)) {
    return ToolSummary(
      'run',
      'Ran',
      _oneLine(command.isEmpty ? input : command),
    );
  }
  return ToolSummary(
    'other',
    name.isEmpty ? 'Tool' : name,
    _oneLine(path.isEmpty ? arg(['description', 'prompt']) : path),
  );
}

/// "Ran 2 commands, read 3 files" for a run of consecutive tool steps.
String groupLabel(List<ChatItem> tools, {bool indonesian = false}) {
  if (tools.length == 1) {
    final s = summarizeTool(tools.first.name, tools.first.text);
    if (!indonesian) return s.line;
    return s.target.isEmpty
        ? s.indonesianVerb
        : '${s.indonesianVerb} ${s.target}';
  }
  final counts = <String, int>{};
  for (final tool in tools) {
    final kind = summarizeTool(tool.name, tool.text).kind;
    if (kind != 'wait') counts[kind] = (counts[kind] ?? 0) + 1;
  }
  if (counts.isEmpty) {
    return indonesian ? 'Menunggu output' : 'Waited for output';
  }
  String plural(int n, String one, String many) => '$n ${n == 1 ? one : many}';
  final parts = [
    for (final entry in counts.entries)
      if (indonesian)
        switch (entry.key) {
          'run' => 'menjalankan ${entry.value} perintah',
          'read' => 'membaca ${entry.value} file',
          'edit' => 'mengedit ${entry.value} file',
          'search' => 'mencari ${entry.value} pola',
          'web' => 'mengambil ${entry.value} halaman',
          'plan' => 'memperbarui rencana',
          _ => 'memakai ${entry.value} alat',
        }
      else
        switch (entry.key) {
          'run' => 'ran ${plural(entry.value, 'command', 'commands')}',
          'read' => 'read ${plural(entry.value, 'file', 'files')}',
          'edit' => 'edited ${plural(entry.value, 'file', 'files')}',
          'search' => 'searched ${plural(entry.value, 'pattern', 'patterns')}',
          'web' => 'fetched ${plural(entry.value, 'page', 'pages')}',
          'plan' => 'updated plan',
          _ => 'used ${plural(entry.value, 'tool', 'tools')}',
        },
  ];
  final joined = parts.join(', ');
  return joined[0].toUpperCase() + joined.substring(1);
}

String _shortPath(String path) {
  final parts = path
      .split(RegExp(r'[\\/]'))
      .where((p) => p.isNotEmpty)
      .toList();
  return parts.length <= 2 ? path : parts.sublist(parts.length - 2).join('/');
}

String _oneLine(String value) {
  final line = value.trim().split('\n').first.trim();
  return line.length > 90 ? '${line.substring(0, 89)}…' : line;
}

final _imagePath = RegExp(
  r'''(?:[A-Za-z]:[\\/]|/|~[\\/])[^"'<>|\n*?]+?\.(?:png|jpe?g|gif|webp|bmp)\b''',
  caseSensitive: false,
);

/// Image files a tool step reads or sends (a screenshot the agent looked at,
/// a file it shared), shown as thumbnails under the step.
List<String> toolImages(ChatItem tool) {
  if (tool.kind != ChatKind.tool || tool.name == 'screen') return const [];
  final kind = summarizeTool(tool.name, tool.text).kind;
  if (kind == 'edit' || kind == 'run' || kind == 'search') return const [];
  final paths = <String>{};
  try {
    final value = jsonDecode(tool.text);
    if (value is Json) {
      for (final v in value.values) {
        final candidates = v is List ? v : [v];
        for (final c in candidates) {
          if (c is String &&
              _imagePath.hasMatch(c) &&
              _imagePath.firstMatch(c)![0] == c.trim()) {
            paths.add(c.trim());
          }
        }
      }
    }
  } on FormatException {
    // Not JSON: no paths to take from it.
  }
  return paths.toList();
}

final _relativeImage = RegExp(
  r'(?<![\w/\\.:-])(?:[\w.\-]+[\\/])*[\w\-][\w.\-]*\.(?:png|jpe?g|gif|webp)\b',
  caseSensitive: false,
);

/// Image files the agent names in a reply (`docs/preview.png`, an absolute
/// path, or `![](…)`), resolved against the session folder: shown under the
/// reply like Claude Code shows a shared preview.
List<String> mentionedImages(String text, String cwd) {
  final found = <String>[];
  final taken = <(int, int)>[];
  for (final m in _imagePath.allMatches(text)) {
    found.add(m[0]!.trim());
    taken.add((m.start, m.end));
  }
  for (final m in _relativeImage.allMatches(text)) {
    if (taken.any((t) => m.start < t.$2 && m.end > t.$1)) continue;
    if (cwd.isEmpty) continue;
    final sep = cwd.contains(r'\') ? r'\' : '/';
    final rel = m[0]!.replaceAll(RegExp(r'[\\/]'), sep);
    found.add('${cwd.replaceAll(RegExp(r'[\\/]+$'), '')}$sep$rel');
  }
  return found.toSet().take(4).toList();
}
