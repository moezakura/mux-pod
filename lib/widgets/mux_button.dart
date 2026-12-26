import 'package:flutter/material.dart';

import '../theme/mux_tokens.dart';
import 'mux_press.dart';

enum MuxButtonVariant { primary, default_, quiet, danger, dangerFilled }

class MuxButton extends StatelessWidget {
  const MuxButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.variant = MuxButtonVariant.default_,
    this.expanded = false,
    this.busy = false,
    this.minHeight = 44,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final MuxButtonVariant variant;
  final bool expanded;
  final bool busy;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final interactive = enabled && !busy;
    return Semantics(
      container: true,
      button: true,
      enabled: interactive,
      label: label,
      onTap: interactive ? onPressed : null,
      child: _MuxButtonSurface(
        label: label,
        onPressed: interactive ? onPressed : null,
        icon: icon,
        variant: variant,
        expanded: expanded,
        busy: busy,
        minHeight: minHeight,
        dimmed: !enabled,
      ),
    );
  }
}

class _MuxButtonSurface extends StatefulWidget {
  const _MuxButtonSurface({
    required this.label,
    required this.onPressed,
    required this.icon,
    required this.variant,
    required this.expanded,
    required this.busy,
    required this.minHeight,
    required this.dimmed,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final MuxButtonVariant variant;
  final bool expanded;
  final bool busy;
  final double minHeight;
  final bool dimmed;

  @override
  State<_MuxButtonSurface> createState() => _MuxButtonSurfaceState();
}

class _MuxButtonSurfaceState extends State<_MuxButtonSurface> {
  bool _pressed = false;

  bool get _interactive => widget.onPressed != null && !widget.busy;

  bool get _tracksPress =>
      _interactive &&
      (widget.variant == MuxButtonVariant.primary ||
          widget.variant == MuxButtonVariant.dangerFilled);

  void _setPressed(bool value) {
    if (!_tracksPress || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final height = widget.minHeight < MuxSizes.ctlH
        ? MuxSizes.ctlH
        : widget.minHeight;

    final filled =
        widget.variant == MuxButtonVariant.primary ||
        widget.variant == MuxButtonVariant.dangerFilled;
    final Color foreground;
    final Color? background;
    if (widget.dimmed) {
      if (filled) {
        foreground = tokens.t2;
        background = tokens.fill2;
      } else {
        foreground = tokens.t4;
        background = widget.variant == MuxButtonVariant.default_
            ? tokens.fill2
            : null;
      }
    } else {
      switch (widget.variant) {
        case MuxButtonVariant.primary:
          foreground = MuxTokens.onAccent;
          background = _pressed && _interactive
              ? tokens.accentFillHover
              : tokens.accentFill;
          break;
        case MuxButtonVariant.default_:
          foreground = tokens.t1;
          // MuxPress overlays the fill2 press tint on the resting fill2 face.
          background = tokens.fill2;
          break;
        case MuxButtonVariant.quiet:
          foreground = tokens.t2;
          background = null;
          break;
        case MuxButtonVariant.danger:
          foreground = tokens.badInk;
          background = null;
          break;
        case MuxButtonVariant.dangerFilled:
          foreground = MuxTokens.onAccent;
          background = _pressed && _interactive
              ? tokens.badFillHover
              : tokens.badFill;
          break;
      }
    }

    final labelStyle = tokens.textSub.copyWith(
      color: foreground,
      fontWeight: widget.variant == MuxButtonVariant.primary
          ? FontWeight.w600
          : FontWeight.w500,
    );

    final text = Text(
      widget.label,
      textAlign: TextAlign.center,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: labelStyle,
    );

    final content = Row(
      mainAxisSize: widget.expanded ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, size: 17, color: foreground),
          const SizedBox(width: 8),
        ],
        Flexible(child: text),
      ],
    );

    final face = Stack(
      alignment: Alignment.center,
      children: [
        if (widget.busy) Opacity(opacity: 0, child: content) else content,
        if (widget.busy)
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
          ),
      ],
    );

    final radius = BorderRadius.circular(MuxRadii.rCtl);
    Widget button = Listener(
      onPointerDown: _tracksPress ? (_) => _setPressed(true) : null,
      onPointerUp: _tracksPress ? (_) => _setPressed(false) : null,
      onPointerCancel: _tracksPress ? (_) => _setPressed(false) : null,
      child: ExcludeSemantics(
        child: MuxPress(
          dip: true,
          borderRadius: MuxRadii.rCtl,
          onTap: _interactive ? widget.onPressed : null,
          child: AnimatedContainer(
            duration: _pressed || reduceMotion
                ? Duration.zero
                : MuxMotion.pressFade,
            curve: MuxMotion.out,
            constraints: BoxConstraints(minHeight: height),
            padding: EdgeInsets.symmetric(
              horizontal: widget.expanded
                  ? MuxSpacing.cardIn
                  : MuxSpacing.pagePad,
              vertical: MuxSpacing.gapSm,
            ),
            decoration: BoxDecoration(
              color: background ?? Colors.transparent,
              borderRadius: radius,
            ),
            child: ExcludeSemantics(
              child: Align(
                alignment: Alignment.center,
                widthFactor: 1,
                heightFactor: 1,
                child: face,
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.expanded) {
      button = SizedBox(width: double.infinity, child: button);
    }
    if (widget.dimmed && !filled) {
      button = Opacity(opacity: 0.4, child: button);
    }
    return button;
  }
}

class MuxIconButton extends StatelessWidget {
  const MuxIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.iconSize = 19,
    this.color,
    this.size = 44,
    this.borderRadius,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double iconSize;
  final Color? color;
  final double size;
  final double? borderRadius;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final enabled = onPressed != null;
    final ink = color ?? (enabled ? tokens.t2 : tokens.t4);
    return Semantics(
      container: true,
      button: true,
      enabled: enabled,
      label: tooltip,
      onTap: enabled ? onPressed : null,
      child: Tooltip(
        message: tooltip,
        excludeFromSemantics: true,
        child: ExcludeSemantics(
          child: MuxPress(
            dip: true,
            borderRadius: borderRadius ?? MuxRadii.rCtl,
            onTap: onPressed,
            child: ExcludeSemantics(
              child: SizedBox(
                width: size,
                height: size,
                child: Center(
                  child: Icon(icon, size: iconSize, color: ink),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
