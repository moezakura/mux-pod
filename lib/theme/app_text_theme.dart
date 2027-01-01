import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'mux_tokens.dart';

/// Geist ベースのテキストテーマと JetBrains Mono のモノスペーススタイルを定義する。
class AppTextTheme {
  AppTextTheme._();

  static const String _family = 'Geist';

  static TextStyle _geist({
    required double size,
    required double height,
    required FontWeight weight,
    required int wght,
    required Color color,
    double? letterSpacing,
  }) {
    return TextStyle(
      fontFamily: _family,
      fontSize: size,
      height: height / size,
      fontWeight: weight,
      fontVariations: [FontVariation('wght', wght.toDouble())],
      letterSpacing: letterSpacing,
      color: color,
    );
  }

  /// トークンの型階梯に沿った Geist テキストテーマ。
  static TextTheme geist(MuxTokens tokens) {
    return TextTheme(
      displayLarge: _geist(
        size: 28,
        height: 34,
        weight: FontWeight.w600,
        wght: 600,
        color: tokens.t1,
        letterSpacing: -0.56,
      ),
      displayMedium: _geist(
        size: 24,
        height: 30,
        weight: FontWeight.w600,
        wght: 600,
        color: tokens.t1,
        letterSpacing: -0.48,
      ),
      displaySmall: _geist(
        size: 22,
        height: 28,
        weight: FontWeight.w600,
        wght: 600,
        color: tokens.t1,
        letterSpacing: -0.44,
      ),
      headlineLarge: _geist(
        size: 20,
        height: 26,
        weight: FontWeight.w600,
        wght: 600,
        color: tokens.t1,
        letterSpacing: -0.40,
      ),
      headlineMedium: _geist(
        size: 18,
        height: 24,
        weight: FontWeight.w600,
        wght: 600,
        color: tokens.t1,
        letterSpacing: -0.36,
      ),
      headlineSmall: tokens.textTitle,
      titleLarge: tokens.textTitle,
      titleMedium: tokens.textSub,
      titleSmall: tokens.textSub,
      bodyLarge: tokens.textBody,
      bodyMedium: _geist(
        size: 15,
        height: 20,
        weight: FontWeight.w400,
        wght: 400,
        color: tokens.t1,
        letterSpacing: -0.30,
      ),
      bodySmall: tokens.textMeta,
      labelLarge: tokens.textSub,
      labelMedium: tokens.textMeta,
      labelSmall: tokens.textCap,
    );
  }

  static TextTheme build(MuxTokens tokens) => geist(tokens);

  /// JetBrains Mono モノスペースフォント。
  static TextStyle get mono {
    return GoogleFonts.jetBrainsMono(fontWeight: FontWeight.w400);
  }
}
