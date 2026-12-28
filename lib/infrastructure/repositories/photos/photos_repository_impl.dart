import 'package:flutter/services.dart';
import 'package:jarwo_terminal_mobile/domain/repositories/photos/photos_repository.dart';

class PhotosRepositoryImpl implements PhotosRepository {
  const PhotosRepositoryImpl();

  static const _channel = MethodChannel('id.jarwo.terminal/photos');

  @override
  Future<PhotoAccess> access() => _access('access');

  @override
  Future<PhotoAccess> ask() => _access('ask');

  Future<PhotoAccess> _access(String method) async {
    final name = await _channel.invokeMethod<String>(method);
    return PhotoAccess.values.asNameMap()[name] ?? PhotoAccess.none;
  }

  @override
  Future<void> openSettings() => _channel.invokeMethod<void>('settings');

  @override
  Future<List<int>> page(int offset, int count) async =>
      await _channel.invokeListMethod<int>('page', {
        'offset': offset,
        'count': count,
      }) ??
      const [];

  @override
  Future<Uint8List> thumbnail(int id, int size) async => (await _channel
      .invokeMethod<Uint8List>('thumbnail', {'id': id, 'size': size}))!;
}
