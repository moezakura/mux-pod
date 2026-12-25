import 'dart:async';

import 'package:flutter/widgets.dart';

/// A discrete blink only while the app and terminal route are visible.
class CaretBlinkController extends ValueNotifier<bool>
    with WidgetsBindingObserver {
  CaretBlinkController() : super(true) {
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _foreground = state == null || state == AppLifecycleState.resumed;
    _update();
  }

  Timer? _timer;
  bool _foreground = true;
  bool _visible = true;

  // Count half-second ticks rather than scheduling a second idle timer.
  int _ticksLeft = 0;

  void onInput() {
    if (!_foreground || !_visible) return;
    _ticksLeft = 20;
    _update();
  }

  void setVisible(bool visible) {
    if (_visible == visible) return;
    _visible = visible;
    _update();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_foreground == (state == AppLifecycleState.resumed)) return;
    _foreground = state == AppLifecycleState.resumed;
    _update();
  }

  void _update() {
    if (!_foreground || !_visible) {
      _timer?.cancel();
      _timer = null;
      value = true;
    } else if (_timer == null) {
      _ticksLeft = 20;
      _timer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
        if (--_ticksLeft == 0) {
          timer.cancel();
          _timer = null;
          value = true;
        } else {
          value = !value;
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }
}
