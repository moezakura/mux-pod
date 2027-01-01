import 'dart:async';

import 'package:flutter/gestures.dart' show kTouchSlop;
import 'package:flutter/material.dart';

import '../theme/mux_tokens.dart';

class MuxKeyRow extends StatelessWidget {
  const MuxKeyRow({
    super.key,
    required this.children,
    this.controller,
    this.height = MuxSizes.keyRow,
    this.trailing,
    this.semanticLabel,
  });

  final List<Widget> children;
  final ScrollController? controller;
  final double height;
  final Widget? trailing;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final content = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) content.add(const SizedBox(width: MuxSpacing.gapSm));
      content.add(children[i]);
    }
    final verticalPad = ((height - 40) / 2).clamp(0.0, 4.0);
    final scroll = SingleChildScrollView(
      controller: controller,
      scrollDirection: Axis.horizontal,
      physics: const ClampingScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: 6, vertical: verticalPad),
      child: Row(mainAxisSize: MainAxisSize.min, children: content),
    );
    Widget result = SizedBox(
      height: height,
      child: Row(
        children: [
          Expanded(child: scroll),
          if (trailing != null)
            Padding(padding: const EdgeInsets.only(right: 6), child: trailing),
        ],
      ),
    );
    if (semanticLabel != null) {
      result = Semantics(label: semanticLabel, child: result);
    }
    return result;
  }
}

class MuxKeyCap extends StatefulWidget {
  const MuxKeyCap({
    super.key,
    this.label,
    this.child,
    this.icon,
    this.onTap,
    this.onLongPress,
    this.onHold,
    this.holdDuration = const Duration(milliseconds: 400),
    this.onSwipeUp,
    this.minWidth = 44,
    this.maxWidth,
    this.height = 40,
    this.active = false,
    this.locked = false,
    this.accent = false,
    this.semanticLabel,
  });

  final String? label;
  final Widget? child;
  final IconData? icon;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onHold;
  final Duration holdDuration;
  final VoidCallback? onSwipeUp;
  final double minWidth;
  final double? maxWidth;
  final double height;
  final bool active;
  final bool locked;
  final bool accent;
  final String? semanticLabel;

  @override
  State<MuxKeyCap> createState() => _MuxKeyCapState();
}

class _MuxKeyCapState extends State<MuxKeyCap> {
  Timer? _holdTimer;
  bool _pressed = false;
  bool _holdFired = false;
  double _dragDy = 0;
  Offset? _downPosition;

  @override
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }

  void _cancelHold() {
    _holdTimer?.cancel();
    _holdTimer = null;
  }

  void _onPointerDown(PointerDownEvent event) {
    _downPosition = event.position;
    setState(() {
      _pressed = true;
      _holdFired = false;
    });
    if (widget.onHold != null) {
      _cancelHold();
      _holdTimer = Timer(widget.holdDuration, () {
        if (!mounted) return;
        _holdFired = true;
        widget.onHold!.call();
      });
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    final down = _downPosition;
    if (down == null || (event.position - down).distance <= kTouchSlop) {
      return;
    }
    _cancelHold();
    if (_pressed) setState(() => _pressed = false);
  }

  void _onPointerUp(PointerUpEvent event) {
    _downPosition = null;
    _cancelHold();
    if (_pressed) setState(() => _pressed = false);
  }

  void _onPointerCancel(PointerCancelEvent event) {
    _downPosition = null;
    _cancelHold();
    if (_pressed) setState(() => _pressed = false);
  }

  void _handleTap() {
    if (_holdFired) return;
    widget.onTap?.call();
  }

  void _handleLongPress() {
    _cancelHold();
    if (_pressed) setState(() => _pressed = false);
    widget.onLongPress?.call();
  }

  void _handleVerticalDragStart(DragStartDetails details) {
    _cancelHold();
    _dragDy = 0;
  }

  void _handleVerticalDragUpdate(DragUpdateDetails details) {
    _dragDy += details.delta.dy;
  }

  void _handleVerticalDragEnd(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final swipedUp = _dragDy < -16 || velocity < -100;
    _dragDy = 0;
    if (swipedUp) widget.onSwipeUp?.call();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final background = widget.active
        ? (_pressed ? tokens.accentFillHover : tokens.accentFill)
        : (_pressed ? tokens.fill3 : tokens.fill2);
    final foreground = widget.active
        ? MuxTokens.onAccent
        : (widget.accent ? tokens.accentInk : tokens.t1);
    final labelStyle = tokens.textMeta.copyWith(
      fontSize: 13,
      height: 16 / 13,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      color: foreground,
    );

    Widget content;
    if (widget.child != null) {
      content = widget.child!;
    } else {
      final items = <Widget>[];
      if (widget.locked) {
        items.add(Icon(Icons.lock_outline, size: 12, color: foreground));
      }
      if (widget.icon != null) {
        items.add(Icon(widget.icon, size: 16, color: foreground));
      }
      if (widget.label != null) {
        if (items.isNotEmpty) items.add(const SizedBox(width: 4));
        Widget label = Text(
          widget.label!,
          maxLines: 1,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: labelStyle,
        );
        if (widget.maxWidth != null) label = Flexible(child: label);
        items.add(label);
      }
      content = Row(mainAxisSize: MainAxisSize.min, children: items);
    }

    final cap = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap == null ? null : _handleTap,
      onLongPress: widget.onLongPress == null ? null : _handleLongPress,
      onVerticalDragStart: widget.onSwipeUp == null
          ? null
          : _handleVerticalDragStart,
      onVerticalDragUpdate: widget.onSwipeUp == null
          ? null
          : _handleVerticalDragUpdate,
      onVerticalDragEnd: widget.onSwipeUp == null
          ? null
          : _handleVerticalDragEnd,
      child: AnimatedContainer(
        duration: _pressed || reduceMotion
            ? Duration.zero
            : MuxMotion.pressFade,
        curve: MuxMotion.out,
        height: widget.height,
        constraints: BoxConstraints(
          minWidth: widget.minWidth < 44 ? 44 : widget.minWidth,
          maxWidth: widget.maxWidth ?? double.infinity,
        ),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(MuxRadii.rCtl),
        ),
        child: content,
      ),
    );

    final hasAction =
        widget.onTap != null ||
        widget.onLongPress != null ||
        widget.onHold != null ||
        widget.onSwipeUp != null;
    final hasOwnLabel = widget.semanticLabel != null || widget.label != null;
    final visual = Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerCancel,
      child: cap,
    );
    return Semantics(
      button: hasAction,
      enabled: hasAction,
      selected: widget.active,
      label: widget.semanticLabel ?? widget.label,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: hasOwnLabel ? ExcludeSemantics(child: visual) : visual,
    );
  }
}
