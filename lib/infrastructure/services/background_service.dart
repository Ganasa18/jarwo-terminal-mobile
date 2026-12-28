import 'dart:io';

import 'package:flutter/services.dart';

/// Android's side of staying connected in the background: a foreground
/// service with its own notification, and a notification per session that
/// asks for permission. Elsewhere every call does nothing.
class BackgroundService {
  const BackgroundService._();

  static const _channel = MethodChannel('id.jarwo.terminal/background');

  static Future<T?> _call<T>(
    String method, [
    Map<String, Object?>? args,
  ]) async {
    if (!Platform.isAndroid) return null;
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on Object {
      // A missing notification never blocks the app itself.
      return null;
    }
  }

  /// Starts the service; Android only allows it while the app is visible.
  static Future<bool> start(String text) async =>
      await _call<bool>('start', {'text': text}) ?? false;

  static Future<void> status(String text) => _call('status', {'text': text});

  static Future<void> stop() => _call('stop');

  static Future<void> ask(String id, String title, String text) =>
      _call('ask', {'id': id, 'title': title, 'text': text});

  static Future<void> clear(String id) => _call('clear', {'id': id});

  static Future<bool> notify(
    String id,
    String title,
    String text, {
    String kind = 'question',
    String? permissionId,
    List<String> options = const [],
  }) async =>
      await _call<bool>('notify', {
        'id': id,
        'title': title,
        'text': text,
        'kind': kind,
        'permission_id': permissionId,
        'options': options,
      }) ??
      false;

  static Future<Map<String, dynamic>?> initialAction() async {
    final value = await _call<Map>('initialAction');
    return value == null ? null : Map<String, dynamic>.from(value);
  }

  static Future<void> requestPermission() => _call('requestPermission');

  /// The session whose notification started the app, if any.
  static Future<String?> initialSession() => _call<String>('initialSession');

  /// Called with the session of a notification tapped while the app runs.
  static void onOpen(
    void Function(String id) open, {
    void Function(Map<String, dynamic>)? action,
  }) {
    if (!Platform.isAndroid) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'open' && call.arguments is String) {
        open(call.arguments as String);
      } else if (call.method == 'action' && call.arguments is Map) {
        action?.call(Map<String, dynamic>.from(call.arguments as Map));
      }
    });
  }
}
