import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_models.dart';

/// A document of a session on the PC: one the owner sent, or one its agent
/// made (Buddy's `files_v1`).
class SharedFile {
  const SharedFile(
    this.path,
    this.name, {
    this.size = 0,
    this.at = 0,
    this.stamp = '',
  });

  SharedFile.fromJson(Json j)
    : path = text(j, 'path'),
      name = text(j, 'name', fileName(text(j, 'path'))),
      size = number(j, 'size'),
      at = number(j, 'at'),
      stamp = text(j, 'stamp');

  /// From a path alone, when the PC says no more about it.
  SharedFile.named(String path) : this(path, fileName(path));

  final String path, name, stamp;

  /// Bytes, and the time it was last saved; 0 when unknown.
  final int size, at;

  /// The same file in the same version.
  String get key => '$path|$stamp';

  @override
  bool operator ==(Object other) =>
      other is SharedFile &&
      other.key == key &&
      other.name == name &&
      other.size == size;
  @override
  int get hashCode => Object.hash(key, name, size);
}

List<SharedFile> sharedFiles(Object? value) => [
  for (final item in objects(value))
    if (text(item, 'path').isNotEmpty) SharedFile.fromJson(item),
];

/// A path's last part, without the time the PC put before a sent file.
String fileName(String path) =>
    path.split(RegExp(r'[\\/]')).last.replaceFirst(RegExp(r'^\d{13}-'), '');

enum FileLook {
  sheet,
  pdf,
  document,
  slides,
  archive,
  picture,
  app,
  video,
  text,
}

String fileExtension(String name) {
  final dot = name.lastIndexOf('.');
  return dot < 0 ? '' : name.substring(dot + 1).toLowerCase();
}

FileLook fileLook(String name) => switch (fileExtension(name)) {
  'xls' || 'xlsx' || 'ods' || 'csv' || 'tsv' => FileLook.sheet,
  'pdf' => FileLook.pdf,
  'doc' || 'docx' || 'odt' || 'rtf' || 'epub' => FileLook.document,
  'ppt' || 'pptx' || 'odp' => FileLook.slides,
  'zip' => FileLook.archive,
  'png' ||
  'jpg' ||
  'jpeg' ||
  'webp' ||
  'gif' ||
  'bmp' ||
  'heic' => FileLook.picture,
  'apk' => FileLook.app,
  'mp4' => FileLook.video,
  _ => FileLook.text,
};

/// What the PC takes (routes/ws/files.rs keeps the same list).
const _sendable = {
  ...{'doc', 'docx', 'odt', 'rtf', 'pdf', 'xls', 'xlsx', 'ods', 'csv', 'tsv'},
  ...{'ppt', 'pptx', 'odp', 'epub', 'zip', 'md', 'markdown', 'txt', 'html'},
  ...{'htm', 'log', 'json', 'jsonl', 'xml', 'yaml', 'yml', 'toml', 'ini'},
  ...{'sql', 'css', 'ts', 'tsx', 'jsx', 'py', 'rs', 'dart', 'kt', 'java'},
  ...{'go', 'c', 'h', 'cpp', 'php', 'rb', 'svg', 'ics', 'vcf', 'srt'},
  ...{'png', 'jpg', 'jpeg', 'webp', 'gif', 'bmp', 'heic'},
};
bool canSendFile(String name) => _sendable.contains(fileExtension(name));

const maxFileBytes = 25 * 1024 * 1024;

/// "182 KB", "1,4 MB" (English: "1.4 MB").
String fileSize(int bytes, {required bool indonesian}) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
  final mb = (bytes / 1024 / 1024).toStringAsFixed(1);
  return '${indonesian ? mb.replaceAll('.', ',') : mb} MB';
}
