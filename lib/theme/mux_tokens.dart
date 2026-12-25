import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Single source of truth for the Tern "Geist Glass" colours, type and motion.
@immutable
class MuxTokens extends ThemeExtension<MuxTokens> {
  /// Foreground on accentFill surfaces (primary buttons and active key caps).
  static const Color onAccent = Color(0xFFFFFFFF);
  const MuxTokens({
    required this.bg1,
    required this.bg2,
    required this.bg3,
    required this.bg4,
    required this.bg5,
    required this.bg6,
    required this.t1,
    required this.t2,
    required this.t3,
    required this.t4,
    required this.accent,
    required this.accentInk,
    required this.accentFill,
    required this.live,
    required this.liveInk,
    required this.liveFill,
    required this.ok,
    required this.okInk,
    required this.okFill,
    required this.warn,
    required this.warnInk,
    required this.warnFill,
    required this.bad,
    required this.badInk,
    required this.badFill,
    required this.l1,
    required this.l2,
    required this.l3,
    required this.l4,
    required this.ink,
    required this.brightness,
  });

  final Color bg1, bg2, bg3, bg4, bg5, bg6;
  final Color t1, t2, t3, t4;
  final Color accent, accentInk, accentFill;
  final Color live, liveInk, liveFill;
  final Color ok, okInk, okFill;
  final Color warn, warnInk, warnFill;
  final Color bad, badInk, badFill;
  final Color l1, l2, l3, l4;
  final Color ink;
  final Brightness brightness;

  bool get _isLight => brightness == Brightness.light;

  Color get fill1 => ink.withValues(alpha: 0.03);
  Color get fill2 => ink.withValues(alpha: 0.06);
  Color get fill3 => ink.withValues(alpha: 0.10);
  Color get fill4 => ink.withValues(alpha: 0.15);

  Color _tint(Color hue) => hue.withValues(alpha: _isLight ? 0.10 : 0.12);
  Color _tintStrong(Color hue) => hue.withValues(alpha: _isLight ? 0.16 : 0.20);
  Color _border(Color hue) => hue.withValues(alpha: 0.22);
  Color _ring(Color hue) => hue.withValues(alpha: 0.55);
  Color _fillHover(Color fill) =>
      Color.lerp(fill, _isLight ? Colors.black : Colors.white, 0.12)!;
  Color _fillPress(Color fill) =>
      Color.lerp(fill, _isLight ? Colors.black : Colors.white, 0.20)!;

  Color get accentTint => _tint(accent);
  Color get accentTintStrong => _tintStrong(accent);
  Color get accentBorder => _border(accent);
  Color get accentRing => _ring(accent);
  Color get accentFillHover => _fillHover(accentFill);
  Color get accentFillPress => _fillPress(accentFill);

  Color get liveTint => _tint(live);
  Color get liveTintStrong => _tintStrong(live);
  Color get liveBorder => _border(live);
  Color get liveRing => _ring(live);
  Color get liveFillHover => _fillHover(liveFill);
  Color get liveFillPress => _fillPress(liveFill);

  Color get okTint => _tint(ok);
  Color get okTintStrong => _tintStrong(ok);
  Color get okBorder => _border(ok);
  Color get okRing => _ring(ok);
  Color get okFillHover => _fillHover(okFill);
  Color get okFillPress => _fillPress(okFill);

  Color get warnTint => _tint(warn);
  Color get warnTintStrong => _tintStrong(warn);
  Color get warnBorder => _border(warn);
  Color get warnRing => _ring(warn);
  Color get warnFillHover => _fillHover(warnFill);
  Color get warnFillPress => _fillPress(warnFill);

  Color get badTint => _tint(bad);
  Color get badTintStrong => _tintStrong(bad);
  Color get badBorder => _border(bad);
  Color get badRing => _ring(bad);
  Color get badFillHover => _fillHover(badFill);
  Color get badFillPress => _fillPress(badFill);

  Color get popEdge => l2;

  /// Floating glass face: Tern's tinted modal/popover material approximated
  /// over Flutter's backdrop blur.
  Color get glassFill => bg6.withValues(alpha: _isLight ? 0.64 : 0.60);

  /// Backdrop blur sigma for floating glass surfaces.
  double get glassBlurSigma => 24;

  Color get modalDim => Colors.black.withValues(alpha: _isLight ? 0.50 : 0.55);

  /// Sheet scrim: Tern's light ink / dark dim so Medium glass stays visible.
  Color get sheetScrim => _isLight
      ? t1.withValues(alpha: 0.08)
      : Colors.black.withValues(alpha: 0.30);
  Color get selBg => _isLight ? const Color(0xFFFFFFFF) : fill3;
  Color get rowCur => fill3;
  Color get rowPress => Color.lerp(fill3, t1, 0.08)!;
  Color get rowFocus => accentRing;

  static const String _fontFamily = 'Geist';

  TextStyle get textPageTitle => TextStyle(
    fontFamily: _fontFamily,
    fontSize: 23,
    height: 27 / 23,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.62,
    color: t1,
  );

  TextStyle get textTitle => TextStyle(
    fontFamily: _fontFamily,
    fontSize: 17,
    height: 22 / 17,
    fontWeight: FontWeight.w600,
    fontVariations: const [ui.FontVariation('wght', 550)],
    letterSpacing: -0.34,
    color: t1,
  );

  TextStyle get textBody => TextStyle(
    fontFamily: _fontFamily,
    fontSize: 17,
    height: 22 / 17,
    fontWeight: FontWeight.w400,
    letterSpacing: -0.34,
    color: t1,
  );

  TextStyle get textSub => TextStyle(
    fontFamily: _fontFamily,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w500,
    letterSpacing: -0.30,
    color: t1,
  );

  TextStyle get textMeta => TextStyle(
    fontFamily: _fontFamily,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w400,
    color: t3,
  );

  TextStyle get textSection => TextStyle(
    fontFamily: _fontFamily,
    fontSize: 13,
    height: 16 / 13,
    fontWeight: FontWeight.w500,
    color: t3,
  );

  TextStyle get textCap => TextStyle(
    fontFamily: _fontFamily,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w500,
    color: t3,
  );

  static const MuxTokens light = MuxTokens(
    bg1: Color(0xFFEDEDEB),
    bg2: Color(0xFFEFEFEC),
    bg3: Color(0xFFFBFBFA),
    bg4: Color(0xFFF6F6F5),
    bg5: Color(0xFFF0F0EF),
    bg6: Color(0xFFF5F5F4),
    t1: Color(0xFF1B1C20),
    t2: Color(0xFF55575F),
    t3: Color(0xFF6A6C74),
    t4: Color(0xFFB3B5BB),
    accent: Color(0xFF3D6FFF),
    accentInk: Color(0xFF2448C4),
    accentFill: Color(0xFF2F63F0),
    live: Color(0xFFA86AF4),
    liveInk: Color(0xFF7540BD),
    liveFill: Color(0xFF7540BD),
    ok: Color(0xFF2FAE74),
    okInk: Color(0xFF15784B),
    okFill: Color(0xFF167A4D),
    warn: Color(0xFFD98A0B),
    warnInk: Color(0xFF9A5A00),
    warnFill: Color(0xFFA15F00),
    bad: Color(0xFFE5484D),
    badInk: Color(0xFFC4262E),
    badFill: Color(0xFFBF3038),
    l1: Color(0x0F181A2C),
    l2: Color(0x17181A2C),
    l3: Color(0x24181A2C),
    l4: Color(0x38181A2C),
    ink: Color(0xFF181A2C),
    brightness: Brightness.light,
  );

  static const MuxTokens amoled = MuxTokens(
    bg1: Color(0xFF000000),
    bg2: Color(0xFF000000),
    bg3: Color(0xFF000000),
    bg4: Color(0xFF0A0A0C),
    bg5: Color(0xFF121215),
    bg6: Color(0xFF17171A),
    t1: Color(0xFFEDEDED),
    t2: Color(0xFFA1A1A1),
    t3: Color(0xFF8A8A92),
    t4: Color(0xFF55555C),
    accent: Color(0xFF5A8CFF),
    accentInk: Color(0xFF9DBCFF),
    accentFill: Color(0xFF2A5FE0),
    live: Color(0xFFA86AF4),
    liveInk: Color(0xFFA86AF4),
    liveFill: Color(0xFF6D37B5),
    ok: Color(0xFF3ECF8E),
    okInk: Color(0xFF3ECF8E),
    okFill: Color(0xFF137348),
    warn: Color(0xFFF5A524),
    warnInk: Color(0xFFF5A524),
    warnFill: Color(0xFF9C5C00),
    bad: Color(0xFFFF6166),
    badInk: Color(0xFFFF7B7F),
    badFill: Color(0xFFB52C35),
    l1: Color(0x12FFFFFF),
    l2: Color(0x1AFFFFFF),
    l3: Color(0x26FFFFFF),
    l4: Color(0x3DFFFFFF),
    ink: Color(0xFFFFFFFF),
    brightness: Brightness.dark,
  );

  static const MuxTokens dark = MuxTokens(
    bg1: Color(0xFF070709),
    bg2: Color(0xFF09090B),
    bg3: Color(0xFF0F0F12),
    bg4: Color(0xFF17171A),
    bg5: Color(0xFF1D1D20),
    bg6: Color(0xFF232326),
    t1: Color(0xFFEDEDED),
    t2: Color(0xFFA1A1A1),
    t3: Color(0xFF8A8A92),
    t4: Color(0xFF55555C),
    accent: Color(0xFF5A8CFF),
    accentInk: Color(0xFF9DBCFF),
    accentFill: Color(0xFF2A5FE0),
    live: Color(0xFFA86AF4),
    liveInk: Color(0xFFA86AF4),
    liveFill: Color(0xFF6D37B5),
    ok: Color(0xFF3ECF8E),
    okInk: Color(0xFF3ECF8E),
    okFill: Color(0xFF137348),
    warn: Color(0xFFF5A524),
    warnInk: Color(0xFFF5A524),
    warnFill: Color(0xFF9C5C00),
    bad: Color(0xFFFF6166),
    badInk: Color(0xFFFF7B7F),
    badFill: Color(0xFFB52C35),
    l1: Color(0x12FFFFFF),
    l2: Color(0x1AFFFFFF),
    l3: Color(0x26FFFFFF),
    l4: Color(0x3DFFFFFF),
    ink: Color(0xFFFFFFFF),
    brightness: Brightness.dark,
  );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is MuxTokens &&
        other.bg1 == bg1 &&
        other.bg2 == bg2 &&
        other.bg3 == bg3 &&
        other.bg4 == bg4 &&
        other.bg5 == bg5 &&
        other.bg6 == bg6 &&
        other.t1 == t1 &&
        other.t2 == t2 &&
        other.t3 == t3 &&
        other.t4 == t4 &&
        other.accent == accent &&
        other.accentInk == accentInk &&
        other.accentFill == accentFill &&
        other.live == live &&
        other.liveInk == liveInk &&
        other.liveFill == liveFill &&
        other.ok == ok &&
        other.okInk == okInk &&
        other.okFill == okFill &&
        other.warn == warn &&
        other.warnInk == warnInk &&
        other.warnFill == warnFill &&
        other.bad == bad &&
        other.badInk == badInk &&
        other.badFill == badFill &&
        other.l1 == l1 &&
        other.l2 == l2 &&
        other.l3 == l3 &&
        other.l4 == l4 &&
        other.ink == ink &&
        other.brightness == brightness;
  }

  @override
  int get hashCode => Object.hashAll([
    bg1,
    bg2,
    bg3,
    bg4,
    bg5,
    bg6,
    t1,
    t2,
    t3,
    t4,
    accent,
    accentInk,
    accentFill,
    live,
    liveInk,
    liveFill,
    ok,
    okInk,
    okFill,
    warn,
    warnInk,
    warnFill,
    bad,
    badInk,
    badFill,
    l1,
    l2,
    l3,
    l4,
    ink,
    brightness,
  ]);

  @override
  MuxTokens copyWith({
    Color? bg1,
    Color? bg2,
    Color? bg3,
    Color? bg4,
    Color? bg5,
    Color? bg6,
    Color? t1,
    Color? t2,
    Color? t3,
    Color? t4,
    Color? accent,
    Color? accentInk,
    Color? accentFill,
    Color? live,
    Color? liveInk,
    Color? liveFill,
    Color? ok,
    Color? okInk,
    Color? okFill,
    Color? warn,
    Color? warnInk,
    Color? warnFill,
    Color? bad,
    Color? badInk,
    Color? badFill,
    Color? l1,
    Color? l2,
    Color? l3,
    Color? l4,
    Color? ink,
    Brightness? brightness,
  }) {
    return MuxTokens(
      bg1: bg1 ?? this.bg1,
      bg2: bg2 ?? this.bg2,
      bg3: bg3 ?? this.bg3,
      bg4: bg4 ?? this.bg4,
      bg5: bg5 ?? this.bg5,
      bg6: bg6 ?? this.bg6,
      t1: t1 ?? this.t1,
      t2: t2 ?? this.t2,
      t3: t3 ?? this.t3,
      t4: t4 ?? this.t4,
      accent: accent ?? this.accent,
      accentInk: accentInk ?? this.accentInk,
      accentFill: accentFill ?? this.accentFill,
      live: live ?? this.live,
      liveInk: liveInk ?? this.liveInk,
      liveFill: liveFill ?? this.liveFill,
      ok: ok ?? this.ok,
      okInk: okInk ?? this.okInk,
      okFill: okFill ?? this.okFill,
      warn: warn ?? this.warn,
      warnInk: warnInk ?? this.warnInk,
      warnFill: warnFill ?? this.warnFill,
      bad: bad ?? this.bad,
      badInk: badInk ?? this.badInk,
      badFill: badFill ?? this.badFill,
      l1: l1 ?? this.l1,
      l2: l2 ?? this.l2,
      l3: l3 ?? this.l3,
      l4: l4 ?? this.l4,
      ink: ink ?? this.ink,
      brightness: brightness ?? this.brightness,
    );
  }

  @override
  MuxTokens lerp(ThemeExtension<MuxTokens>? other, double t) {
    if (other is! MuxTokens) return this;
    return MuxTokens(
      bg1: Color.lerp(bg1, other.bg1, t)!,
      bg2: Color.lerp(bg2, other.bg2, t)!,
      bg3: Color.lerp(bg3, other.bg3, t)!,
      bg4: Color.lerp(bg4, other.bg4, t)!,
      bg5: Color.lerp(bg5, other.bg5, t)!,
      bg6: Color.lerp(bg6, other.bg6, t)!,
      t1: Color.lerp(t1, other.t1, t)!,
      t2: Color.lerp(t2, other.t2, t)!,
      t3: Color.lerp(t3, other.t3, t)!,
      t4: Color.lerp(t4, other.t4, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentInk: Color.lerp(accentInk, other.accentInk, t)!,
      accentFill: Color.lerp(accentFill, other.accentFill, t)!,
      live: Color.lerp(live, other.live, t)!,
      liveInk: Color.lerp(liveInk, other.liveInk, t)!,
      liveFill: Color.lerp(liveFill, other.liveFill, t)!,
      ok: Color.lerp(ok, other.ok, t)!,
      okInk: Color.lerp(okInk, other.okInk, t)!,
      okFill: Color.lerp(okFill, other.okFill, t)!,
      warn: Color.lerp(warn, other.warn, t)!,
      warnInk: Color.lerp(warnInk, other.warnInk, t)!,
      warnFill: Color.lerp(warnFill, other.warnFill, t)!,
      bad: Color.lerp(bad, other.bad, t)!,
      badInk: Color.lerp(badInk, other.badInk, t)!,
      badFill: Color.lerp(badFill, other.badFill, t)!,
      l1: Color.lerp(l1, other.l1, t)!,
      l2: Color.lerp(l2, other.l2, t)!,
      l3: Color.lerp(l3, other.l3, t)!,
      l4: Color.lerp(l4, other.l4, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      brightness: t < 0.5 ? brightness : other.brightness,
    );
  }
}

extension MuxContext on BuildContext {
  MuxTokens get mux {
    final theme = Theme.of(this);
    return theme.extension<MuxTokens>() ??
        (theme.brightness == Brightness.dark
            ? MuxTokens.dark
            : MuxTokens.light);
  }

  static MuxTokens of(BuildContext context) => context.mux;
}

abstract final class MuxSpacing {
  static const double gapXs = 2;
  static const double gapSm = 6;
  static const double gapMd = 10;
  static const double gapLg = 16;
  static const double pagePad = 16;
  static const double cardIn = 12;
  static const double touchGap = 12;
}

abstract final class MuxRadii {
  static const double rChip = 6;
  static const double rCtl = 8;
  static const double rCard = 12;
  static const double rPanel = 16;
  static const double sheetFloatR = 20;
  static const double sheetLargeR = 12;
  static const double pillR = 28;
}

abstract final class MuxSizes {
  static const double row = 44;
  static const double rowLg = 56;
  static const double ctlH = 44;
  static const double topBar = 52;
  static const double topBarSlim = 44;
  static const double keyRow = 48;
  static const double keyRowCustom = 96;
  static const double bottomNav = 56;
  static const double bottomNavMax = 64;
  static const double pillH = 56;
  static const double pillClear = 84;
  static const double grabberW = 36;
  static const double grabberH = 5;
  static const double sheetInset = 8;
}

abstract final class MuxMotion {
  static const Cubic ease = Cubic(0.2, 0.7, 0.2, 1);
  static const Cubic out = Cubic(0.16, 1, 0.3, 1);
  static const Duration pressFade = Duration(milliseconds: 300);
  static const Duration buttonDip = Duration(milliseconds: 100);
  static const Duration leavePop = Duration(milliseconds: 120);
  static const Duration leaveModal = Duration(milliseconds: 140);
  static const Duration leaveSheet = Duration(milliseconds: 180);
  static const Duration pagePush = Duration(milliseconds: 200);
  static const Duration themeSwitch = Duration(milliseconds: 260);
  static const Duration springDuration = Duration(milliseconds: 500);
  static const Duration springSnapDuration = Duration(milliseconds: 500);
}
