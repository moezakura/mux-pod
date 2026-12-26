import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Android の省電力モード / アニメーション無効設定を監視する。
class MuxMotionPolicy extends ValueNotifier<bool> with WidgetsBindingObserver {
  MuxMotionPolicy({
    MethodChannel channel = _defaultChannel,
    bool Function()? isAndroid,
  }) : _channel = channel,
       _isAndroid = isAndroid ?? (() => Platform.isAndroid),
       super(false);

  static const MethodChannel _defaultChannel = MethodChannel(
    'com.muxpod.app/power_state',
  );

  static final MuxMotionPolicy instance = MuxMotionPolicy();

  final MethodChannel _channel;
  final bool Function() _isAndroid;
  bool _started = false;
  bool _disposed = false;
  Future<void>? _inflight;

  void ensureStarted() {
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    refresh();
  }

  Future<void> refresh() {
    if (!_isAndroid()) return Future.value();
    final existing = _inflight;
    if (existing != null) return existing;
    final future = _load();
    _inflight = future;
    return future.whenComplete(() {
      if (identical(_inflight, future)) _inflight = null;
    });
  }

  Future<void> _load() async {
    try {
      final reduce = await _channel.invokeMethod<bool>('shouldReduceMotion');
      if (!_disposed && reduce != null) {
        value = reduce;
      }
    } catch (_) {
      // ネイティブ未実装の環境では MediaQuery 側の判定だけを使う。
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      refresh();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    if (_started) {
      _started = false;
      WidgetsBinding.instance.removeObserver(this);
    }
    super.dispose();
  }
}
