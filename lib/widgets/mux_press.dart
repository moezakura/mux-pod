import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/mux_tokens.dart';
import 'mux_motion_policy.dart';

class MuxPress extends StatefulWidget {
  const MuxPress({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.borderRadius,
    this.dip = false,
    this.haptic = false,
    this.semanticLabel,
    this.motionPolicy,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double? borderRadius;
  final bool dip;
  final bool haptic;
  final String? semanticLabel;
  final MuxMotionPolicy? motionPolicy;

  @override
  State<MuxPress> createState() => _MuxPressState();
}

class _MuxPressState extends State<MuxPress> {
  bool _down = false;

  MuxMotionPolicy get _policy =>
      widget.motionPolicy ?? MuxMotionPolicy.instance;

  bool get _tappable => widget.onTap != null || widget.onLongPress != null;

  @override
  void initState() {
    super.initState();
    _policy.addListener(_onMotionPolicyChanged);
    _policy.ensureStarted();
  }

  @override
  void didUpdateWidget(MuxPress oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldPolicy = oldWidget.motionPolicy ?? MuxMotionPolicy.instance;
    final newPolicy = _policy;
    if (!identical(oldPolicy, newPolicy)) {
      oldPolicy.removeListener(_onMotionPolicyChanged);
      newPolicy.addListener(_onMotionPolicyChanged);
      newPolicy.ensureStarted();
    }
  }

  @override
  void dispose() {
    _policy.removeListener(_onMotionPolicyChanged);
    super.dispose();
  }

  void _onMotionPolicyChanged() {
    if (mounted) setState(() {});
  }

  void _setDown(bool value) {
    if (_down == value) return;
    setState(() => _down = value);
  }

  void _handleLongPress() {
    if (widget.haptic) HapticFeedback.mediumImpact();
    widget.onLongPress?.call();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final reduceMotion =
        MediaQuery.disableAnimationsOf(context) || _policy.value;
    final pressed = _down;
    final tintDuration = pressed || reduceMotion
        ? Duration.zero
        : MuxMotion.pressFade;

    Widget content = AnimatedContainer(
      duration: tintDuration,
      curve: MuxMotion.out,
      decoration: BoxDecoration(
        color: pressed ? tokens.fill2 : Colors.transparent,
        borderRadius: BorderRadius.circular(
          widget.borderRadius ?? MuxRadii.rCtl,
        ),
      ),
      child: widget.child,
    );

    if (widget.dip) {
      content = AnimatedScale(
        scale: pressed && !reduceMotion ? 0.97 : 1.0,
        duration: reduceMotion ? Duration.zero : MuxMotion.buttonDip,
        curve: MuxMotion.out,
        child: content,
      );
    }

    Widget result = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: _tappable ? (_) => _setDown(true) : null,
      onTapUp: _tappable ? (_) => _setDown(false) : null,
      onTapCancel: _tappable ? () => _setDown(false) : null,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress == null ? null : _handleLongPress,
      child: content,
    );

    if (_tappable) {
      result = Semantics(
        button: true,
        label: widget.semanticLabel,
        child: result,
      );
    }

    return result;
  }
}
