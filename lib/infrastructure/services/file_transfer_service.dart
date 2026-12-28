import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jarwo_terminal_mobile/domain/models/terminal/terminal_models.dart';
import 'package:jarwo_terminal_mobile/domain/models/session/shared_file.dart';
import 'package:jarwo_terminal_mobile/bloc/terminal/terminal_cubit.dart';

/// A document in the message box: a copy on this phone still to be sent, or
/// one that already is on the PC ([remote]).
class PendingFile {
  PendingFile(this.name, this.size, {this.local = '', this.remote = ''});

  final String name, local;
  final int size;
  String remote;

  /// How much of it the PC has, 0 to 1; null while nothing is being sent.
  double? progress;

  /// Its copy in the cache is of no more use.
  void discard() {
    if (local.isEmpty) return;
    unawaited(File(local).delete().then((_) {}, onError: (Object _) {}));
  }
}

enum TransferState { none, running, saved, failed }

class Transfer {
  const Transfer(
    this.state, {
    this.got = 0,
    this.total = 0,
    this.uri = '',
    this.error,
  });

  final TransferState state;
  final int got, total;

  /// Where the phone keeps it, once saved.
  final String uri;
  final Object? error;
}

typedef FileRequest =
    Future<Json> Function(String type, Json params, Duration timeout);

const _channel = MethodChannel('id.jarwo.terminal/files');
const _none = Transfer(TransferState.none);

/// Files going to and coming from the PC, in pieces. Kept per connection, not
/// per page: a download goes on when its session is left.
class FileTransfers extends ChangeNotifier {
  FileTransfers(this._request, {Directory? folder, this.piece = 384 * 1024})
    : _folder = folder ?? Directory.systemTemp {
    unawaited(_restore());
  }

  static final _all = Expando<FileTransfers>();
  static FileTransfers of(TerminalCubit client) =>
      _all[client] ??= FileTransfers(client.request);

  final FileRequest _request;
  final Directory _folder;
  final int piece;
  static const _timeout = Duration(minutes: 1);
  static const _savedPref = 'files.saved', _maxSaved = 200;

  final _transfers = <String, Transfer>{};
  final _cancelled = <String>{};
  final _running = <String, Future<String?>>{};

  Transfer state(SharedFile file) => _transfers[file.key] ?? _none;

  void _set(SharedFile file, Transfer transfer) {
    _transfers[file.key] = transfer;
    notifyListeners();
  }

  Future<void> _restore() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = jsonDecode(prefs.getString(_savedPref) ?? '{}');
      if (saved is! Map) return;
      for (final MapEntry(:key, :value) in saved.entries) {
        if (key is String && value is String) {
          _transfers.putIfAbsent(
            key,
            () => Transfer(TransferState.saved, uri: value),
          );
        }
      }
      notifyListeners();
    } on Object {
      // Without the list every file can be downloaded again.
    }
  }

  Future<void> _remember() async {
    final saved = [
      for (final MapEntry(:key, :value) in _transfers.entries)
        if (value.state == TransferState.saved) (key, value.uri),
    ];
    final last = saved.skip(max(0, saved.length - _maxSaved));
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _savedPref,
        jsonEncode({for (final (key, uri) in last) key: uri}),
      );
    } on Object {
      // Only this run knows it then.
    }
  }

  /// Sends [file] to a session and returns its path on the PC.
  Future<String> send(
    String session,
    PendingFile file,
    VoidCallback onProgress,
  ) async {
    if (file.remote.isNotEmpty) return file.remote;
    final source = await File(file.local).open();
    var upload = '';
    try {
      var offset = 0;
      file.progress = 0;
      onProgress();
      while (true) {
        final bytes = await source.read(piece);
        final reply = await _request('file_put', {
          'id': session,
          if (upload.isEmpty) ...{'name': file.name, 'size': file.size},
          if (upload.isNotEmpty) 'upload': upload,
          'offset': offset,
          'data': base64Encode(bytes),
        }, _timeout);
        upload = text(reply, 'upload');
        offset += bytes.length;
        file.progress = file.size == 0 ? 1 : offset / file.size;
        onProgress();
        final path = text(reply, 'path');
        if (path.isNotEmpty) return file.remote = path;
        if (bytes.isEmpty || upload.isEmpty) {
          throw StateError('Pengiriman file terputus. Kirim ulang.');
        }
      }
    } finally {
      if (file.remote.isEmpty) file.progress = null;
      await source.close();
    }
  }

  void cancel(SharedFile file) {
    if (_running.containsKey(file.key)) _cancelled.add(file.key);
  }

  /// Fetches [file] into Downloads and returns its address on this phone;
  /// null when it was cancelled or failed ([state] says why). A download that
  /// broke off goes on where it stopped.
  Future<String?> download(String session, SharedFile file) {
    final saved = state(file);
    if (saved.state == TransferState.saved) return Future.value(saved.uri);
    return _running[file.key] ??= _download(session, file).whenComplete(() {
      _running.remove(file.key);
      _cancelled.remove(file.key);
    });
  }

  Future<String?> _download(String session, SharedFile file) async {
    final part = File(
      '${_folder.path}/unduh-${file.key.hashCode.toUnsigned(32)}-${file.size}.part',
    );
    // The version being fetched: the file may have been saved anew since the
    // chat named it. What stays in [part] is always of [file]'s own version.
    var stamp = '';
    try {
      final sink = await part.open(mode: FileMode.append);
      final bool whole;
      try {
        whole = await _fetch(session, file, sink, (value) => stamp = value);
      } finally {
        await sink.close();
      }
      if (!whole) {
        await part.delete();
        _set(file, _none);
        return null;
      }
      final uri = await _channel.invokeMethod<String>('save', {
        'path': part.path,
        'name': file.name,
      });
      if (uri == null) throw StateError('File tidak bisa disimpan di HP.');
      _set(file, Transfer(TransferState.saved, uri: uri));
      unawaited(_remember());
      return uri;
    } on Object catch (error) {
      if (stamp != file.stamp && await part.exists()) await part.delete();
      _set(file, Transfer(TransferState.failed, error: _plain(error)));
      return null;
    }
  }

  /// Fills [sink] from where it ends; false when the owner cancelled.
  Future<bool> _fetch(
    String session,
    SharedFile file,
    RandomAccessFile sink,
    void Function(String stamp) version,
  ) async {
    var got = file.stamp.isEmpty ? 0 : await sink.length();
    if (got >= file.size) got = 0;
    var stamp = got > 0 ? file.stamp : '';
    var total = file.size, resumed = got > 0;
    Future<void> from(int at) async {
      await sink.truncate(at);
      await sink.setPosition(at);
    }

    version(stamp);
    await from(got);
    while (true) {
      _set(file, Transfer(TransferState.running, got: got, total: total));
      final Json reply;
      try {
        reply = await _request('file_get', {
          'id': session,
          'path': file.path,
          'offset': got,
          'stamp': stamp,
        }, _timeout);
      } on StateError catch (error) {
        if (!resumed || !error.message.contains('berubah')) rethrow;
        resumed = false;
        version(stamp = '');
        await from(got = 0);
        continue;
      }
      if (_cancelled.contains(file.key)) return false;
      resumed = false;
      final bytes = base64Decode(text(reply, 'data'));
      total = number(reply, 'size');
      version(stamp = text(reply, 'stamp'));
      await sink.writeFrom(bytes);
      got += bytes.length;
      if (got >= total) return true;
      if (bytes.isEmpty) throw StateError('File tidak bisa diunduh.');
    }
  }

  /// Opens or shares a saved file. One deleted from the phone can be
  /// downloaded again.
  Future<void> show(SharedFile file, {bool share = false}) async {
    try {
      await _channel.invokeMethod<void>(share ? 'share' : 'open', {
        'uri': state(file).uri,
        'name': file.name,
        'text': fileLook(file.name) == FileLook.text,
      });
    } on PlatformException catch (error) {
      if (error.code == 'gone') {
        _set(file, _none);
        unawaited(_remember());
      }
      throw _plain(error);
    }
  }
}

Object _plain(Object error) => switch (error) {
  // The general text tells to check the PC first: here a tap goes on.
  StateError(:final message) when message.startsWith('Koneksi terputus') =>
    StateError('Unduhan terputus. Ketuk ulangi untuk melanjutkan.'),
  PlatformException(:final message?) => StateError(message),
  _ => error,
};

/// Documents the owner picks on Android, at most [room], and how many were
/// picked. Null when they cancel; a [StateError] says what went wrong.
Future<(List<PendingFile>, int)?> pickPhoneFiles(int room) async {
  try {
    final value = await _channel.invokeMethod<Object?>('pick', {
      'max': room,
      'limit': maxFileBytes,
    });
    if (value is! Map) return null;
    final files = value['files'];
    return (
      [
        if (files is List)
          for (final item in files.whereType<Map<Object?, Object?>>())
            PendingFile(
              '${item['name']}',
              (item['size'] as num?)?.toInt() ?? 0,
              local: item['path'] as String? ?? '',
            ),
      ],
      (value['picked'] as num?)?.toInt() ?? 0,
    );
  } on PlatformException catch (error) {
    if (error.code == 'cancelled') return null;
    throw _plain(error);
  } on MissingPluginException {
    throw StateError('Lampiran file tersedia di Android.');
  }
}
