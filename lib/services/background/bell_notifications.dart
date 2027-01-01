import 'dart:developer' as developer;

import 'package:flutter/services.dart';

class BellNotifications {
  BellNotifications();

  static const _channel = MethodChannel('com.muxpod.app/bell_notifications');
  static const _tag = 'BellNotifications';

  void Function(String connectionId, String sessionId, String windowId)? _onTap;
  bool _listening = false;

  Future<void> initialize(
    void Function(String connectionId, String sessionId, String windowId) onTap,
  ) async {
    _onTap = onTap;
    _listening = true;
    _channel.setMethodCallHandler(_handleNativeCall);
    try {
      final initialTap = await _channel.invokeMapMethod<String, dynamic>(
        'getInitialTap',
      );
      if (initialTap != null && _listening) {
        _dispatchTap(initialTap);
      }
    } on MissingPluginException {
      developer.log('Bell notification channel unavailable', name: _tag);
    } catch (error) {
      developer.log('Failed to get initial bell tap: $error', name: _tag);
    }
  }

  Future<bool> available() async =>
      await _channel.invokeMethod<bool>('available') ?? false;

  Future<void> show({
    required String connectionId,
    required String sessionId,
    required String windowId,
    required String title,
    required String body,
  }) async {
    if (connectionId.isEmpty ||
        sessionId.isEmpty ||
        windowId.isEmpty ||
        title.trim().isEmpty ||
        body.trim().isEmpty) {
      return;
    }
    try {
      await _channel.invokeMethod<void>('show', {
        'connectionId': connectionId,
        'sessionId': sessionId,
        'windowId': windowId,
        'title': title,
        'body': body,
      });
    } on MissingPluginException {
      developer.log('Bell notification channel unavailable', name: _tag);
    }
  }

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    if (call.method != 'onTap') return;
    final arguments = call.arguments;
    if (arguments is Map) {
      _dispatchTap(arguments);
    }
  }

  void _dispatchTap(Map<dynamic, dynamic> arguments) {
    final connectionId = arguments['connectionId'];
    final sessionId = arguments['sessionId'];
    final windowId = arguments['windowId'];
    if (connectionId is! String ||
        connectionId.isEmpty ||
        sessionId is! String ||
        sessionId.isEmpty ||
        windowId is! String ||
        windowId.isEmpty) {
      return;
    }
    _onTap?.call(connectionId, sessionId, windowId);
  }

  void dispose() {
    _listening = false;
    _onTap = null;
    _channel.setMethodCallHandler(null);
  }
}
