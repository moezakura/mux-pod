import 'package:flutter/material.dart';

import '../services/terminal/tmux_key_display.dart';
import '../theme/mux_tokens.dart';
import 'mux_glass.dart';

/// キーオーバーレイの状態管理
///
/// [ValueNotifier] と異なり、同じ値でも [notifyListeners] を呼ぶため
/// 連打時のパルスアニメーションが正しくトリガーされる。
class KeyOverlayState extends ChangeNotifier {
  String? _text;
  bool _pulse = false;

  String? get text => _text;
  bool get pulse => _pulse;

  void show(String newText) {
    _pulse = _text == newText;
    _text = newText;
    notifyListeners();
  }

  void hide() {
    _text = null;
    _pulse = false;
    notifyListeners();
  }
}

/// キー送信時のオーバーレイ表示ウィジェット
class KeyOverlayWidget extends StatefulWidget {
  final KeyOverlayState overlayState;
  final KeyOverlayPosition position;

  const KeyOverlayWidget({
    super.key,
    required this.overlayState,
    this.position = KeyOverlayPosition.aboveKeyboard,
  });

  @override
  State<KeyOverlayWidget> createState() => _KeyOverlayWidgetState();
}

class _KeyOverlayWidgetState extends State<KeyOverlayWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _pulseAnimation =
        TweenSequence<double>([
          TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.2), weight: 1),
          TweenSequenceItem(tween: Tween(begin: 1.2, end: 1.0), weight: 1),
        ]).animate(
          CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
        );
    widget.overlayState.addListener(_onStateChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _pulseController.stop();
      _pulseController.value = 0;
    }
  }

  @override
  void didUpdateWidget(KeyOverlayWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.overlayState != widget.overlayState) {
      oldWidget.overlayState.removeListener(_onStateChanged);
      widget.overlayState.addListener(_onStateChanged);
    }
  }

  @override
  void dispose() {
    widget.overlayState.removeListener(_onStateChanged);
    _pulseController.dispose();
    super.dispose();
  }

  void _onStateChanged() {
    if (widget.overlayState.pulse && !_reduceMotion) {
      _pulseController.forward(from: 0);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final text = widget.overlayState.text;

    if (widget.position == KeyOverlayPosition.center) {
      return Positioned.fill(
        child: IgnorePointer(
          child: ExcludeSemantics(
            child: Center(child: _buildOverlay(context, text)),
          ),
        ),
      );
    }

    return Positioned(
      top: widget.position == KeyOverlayPosition.belowHeader ? 8 : null,
      bottom: widget.position == KeyOverlayPosition.aboveKeyboard ? 8 : null,
      left: 0,
      right: 0,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: Center(child: _buildOverlay(context, text)),
        ),
      ),
    );
  }

  Widget _buildOverlay(BuildContext context, String? text) {
    final tokens = context.mux;
    return AnimatedOpacity(
      opacity: text != null ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 200),
      child: text != null
          ? ScaleTransition(
              scale: _pulseAnimation,
              child: MuxGlass(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: tokens.l1),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: tokens.textTitle.copyWith(
                      fontFamily: 'monospace',
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: tokens.t1,
                    ),
                  ),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}
