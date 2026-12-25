import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/mux_tokens.dart';

/// Tern-style floating glass surface: blurred backdrop, tinted face and edge.
///
/// Use only for floating chrome (floating sheets, toasts, popovers). Content
/// surfaces, full-height sheets and nested glass stay opaque. Under
/// [MediaQueryData.highContrast], or when [glass] is false, the surface falls
/// back to an opaque `bg6` face without a backdrop filter.
class MuxGlass extends StatelessWidget {
  const MuxGlass({
    super.key,
    required this.child,
    this.borderRadius = BorderRadius.zero,
    this.tint,
    this.blurSigma,
    this.border,
    this.boxShadow = const [],
    this.glass = true,
  });

  final Widget child;
  final BorderRadiusGeometry borderRadius;
  final Color? tint;
  final double? blurSigma;
  final BoxBorder? border;
  final List<BoxShadow> boxShadow;
  final bool glass;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final effectiveGlass = glass && !MediaQuery.of(context).highContrast;
    final effectiveTint = effectiveGlass
        ? (tint ?? tokens.glassFill)
        : tokens.bg6;
    final sigma = blurSigma ?? tokens.glassBlurSigma;

    Widget face = DecoratedBox(
      decoration: BoxDecoration(color: effectiveTint),
      child: child,
    );
    if (effectiveGlass && sigma > 0) {
      face = BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: face,
      );
    }
    final clipped = ClipRRect(borderRadius: borderRadius, child: face);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: boxShadow,
      ),
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(borderRadius: borderRadius, border: border),
        child: clipped,
      ),
    );
  }
}
