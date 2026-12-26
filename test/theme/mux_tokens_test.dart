import 'package:flutter/material.dart';
import 'package:flutter_muxpod/theme/mux_tokens.dart';
import 'package:flutter_test/flutter_test.dart';

void _expectTone(
  MuxTokens tokens, {
  required String name,
  required Color hue,
  required Color fill,
  required Color tint,
  required Color tintStrong,
  required Color border,
  required Color ring,
  required Color fillHover,
  required Color fillPress,
}) {
  final light = tokens.brightness == Brightness.light;
  final mix = light ? Colors.black : Colors.white;
  expect(
    tint,
    hue.withValues(alpha: light ? 0.10 : 0.12),
    reason: '$name tint',
  );
  expect(
    tintStrong,
    hue.withValues(alpha: light ? 0.16 : 0.20),
    reason: '$name tintStrong',
  );
  expect(border, hue.withValues(alpha: 0.22), reason: '$name border');
  expect(ring, hue.withValues(alpha: 0.55), reason: '$name ring');
  expect(fillHover, Color.lerp(fill, mix, 0.12), reason: '$name fillHover');
  expect(fillPress, Color.lerp(fill, mix, 0.20), reason: '$name fillPress');
}

void main() {
  group('MuxTokens light/dark palette', () {
    test('light values match the design contract', () {
      const t = MuxTokens.light;
      expect(t.bg1, const Color(0xFFEDEDEB));
      expect(t.bg2, const Color(0xFFEFEFEC));
      expect(t.bg3, const Color(0xFFFBFBFA));
      expect(t.bg4, const Color(0xFFF6F6F5));
      expect(t.bg5, const Color(0xFFF0F0EF));
      expect(t.bg6, const Color(0xFFF5F5F4));
      expect(t.t1, const Color(0xFF1B1C20));
      expect(t.t2, const Color(0xFF55575F));
      expect(t.t3, const Color(0xFF6A6C74));
      expect(t.t4, const Color(0xFFB3B5BB));
      expect(t.accent, const Color(0xFF3D6FFF));
      expect(t.accentInk, const Color(0xFF2448C4));
      expect(t.accentFill, const Color(0xFF2F63F0));
      expect(t.live, const Color(0xFFA86AF4));
      expect(t.liveInk, const Color(0xFF7540BD));
      expect(t.liveFill, const Color(0xFF7540BD));
      expect(t.ok, const Color(0xFF2FAE74));
      expect(t.okInk, const Color(0xFF15784B));
      expect(t.okFill, const Color(0xFF167A4D));
      expect(t.warn, const Color(0xFFD98A0B));
      expect(t.warnInk, const Color(0xFF9A5A00));
      expect(t.warnFill, const Color(0xFFA15F00));
      expect(t.bad, const Color(0xFFE5484D));
      expect(t.badInk, const Color(0xFFC4262E));
      expect(t.badFill, const Color(0xFFBF3038));
      expect(t.l1, const Color(0x0F181A2C));
      expect(t.l2, const Color(0x17181A2C));
      expect(t.l3, const Color(0x24181A2C));
      expect(t.l4, const Color(0x38181A2C));
      expect(t.ink, const Color(0xFF181A2C));
      expect(t.brightness, Brightness.light);
    });

    test('amoled values keep dark inks with a pure black chrome ladder', () {
      const t = MuxTokens.amoled;
      expect(t.bg1, const Color(0xFF000000));
      expect(t.bg2, const Color(0xFF000000));
      expect(t.bg3, const Color(0xFF000000));
      expect(t.bg4, const Color(0xFF0A0A0C));
      expect(t.bg5, const Color(0xFF121215));
      expect(t.bg6, const Color(0xFF17171A));
      expect(t.t1, MuxTokens.dark.t1);
      expect(t.t2, MuxTokens.dark.t2);
      expect(t.t3, MuxTokens.dark.t3);
      expect(t.t4, MuxTokens.dark.t4);
      expect(t.accent, MuxTokens.dark.accent);
      expect(t.accentInk, MuxTokens.dark.accentInk);
      expect(t.accentFill, MuxTokens.dark.accentFill);
      expect(t.l1, MuxTokens.dark.l1);
      expect(t.ink, MuxTokens.dark.ink);
      expect(t.brightness, Brightness.dark);
      expect(t, isNot(MuxTokens.dark));
    });

    test('dark values match the design contract', () {
      const t = MuxTokens.dark;
      expect(t.bg1, const Color(0xFF070709));
      expect(t.bg2, const Color(0xFF09090B));
      expect(t.bg3, const Color(0xFF0F0F12));
      expect(t.bg4, const Color(0xFF17171A));
      expect(t.bg5, const Color(0xFF1D1D20));
      expect(t.bg6, const Color(0xFF232326));
      expect(t.t1, const Color(0xFFEDEDED));
      expect(t.t2, const Color(0xFFA1A1A1));
      expect(t.t3, const Color(0xFF8A8A92));
      expect(t.t4, const Color(0xFF55555C));
      expect(t.accent, const Color(0xFF5A8CFF));
      expect(t.accentInk, const Color(0xFF9DBCFF));
      expect(t.accentFill, const Color(0xFF2A5FE0));
      expect(t.live, const Color(0xFFA86AF4));
      expect(t.liveInk, const Color(0xFFA86AF4));
      expect(t.liveFill, const Color(0xFF6D37B5));
      expect(t.ok, const Color(0xFF3ECF8E));
      expect(t.okInk, const Color(0xFF3ECF8E));
      expect(t.okFill, const Color(0xFF137348));
      expect(t.warn, const Color(0xFFF5A524));
      expect(t.warnInk, const Color(0xFFF5A524));
      expect(t.warnFill, const Color(0xFF9C5C00));
      expect(t.bad, const Color(0xFFFF6166));
      expect(t.badInk, const Color(0xFFFF7B7F));
      expect(t.badFill, const Color(0xFFB52C35));
      expect(t.l1, const Color(0x12FFFFFF));
      expect(t.l2, const Color(0x1AFFFFFF));
      expect(t.l3, const Color(0x26FFFFFF));
      expect(t.l4, const Color(0x3DFFFFFF));
      expect(t.ink, const Color(0xFFFFFFFF));
      expect(t.brightness, Brightness.dark);
    });
  });

  group('derived tones', () {
    test('fills are ink at 3/6/10/15% alpha', () {
      for (final t in [MuxTokens.light, MuxTokens.dark]) {
        expect(t.fill1.withValues(alpha: 1), t.ink);
        expect(t.fill2.withValues(alpha: 1), t.ink);
        expect(t.fill3.withValues(alpha: 1), t.ink);
        expect(t.fill4.withValues(alpha: 1), t.ink);
        expect(t.fill1.a, closeTo(0.03, 0.001));
        expect(t.fill2.a, closeTo(0.06, 0.001));
        expect(t.fill3.a, closeTo(0.10, 0.001));
        expect(t.fill4.a, closeTo(0.15, 0.001));
      }
    });

    test(
      'semantic tints, borders, rings and fill steps derive from each hue',
      () {
        for (final t in [MuxTokens.light, MuxTokens.dark]) {
          _expectTone(
            t,
            name: 'accent',
            hue: t.accent,
            fill: t.accentFill,
            tint: t.accentTint,
            tintStrong: t.accentTintStrong,
            border: t.accentBorder,
            ring: t.accentRing,
            fillHover: t.accentFillHover,
            fillPress: t.accentFillPress,
          );
          _expectTone(
            t,
            name: 'live',
            hue: t.live,
            fill: t.liveFill,
            tint: t.liveTint,
            tintStrong: t.liveTintStrong,
            border: t.liveBorder,
            ring: t.liveRing,
            fillHover: t.liveFillHover,
            fillPress: t.liveFillPress,
          );
          _expectTone(
            t,
            name: 'ok',
            hue: t.ok,
            fill: t.okFill,
            tint: t.okTint,
            tintStrong: t.okTintStrong,
            border: t.okBorder,
            ring: t.okRing,
            fillHover: t.okFillHover,
            fillPress: t.okFillPress,
          );
          _expectTone(
            t,
            name: 'warn',
            hue: t.warn,
            fill: t.warnFill,
            tint: t.warnTint,
            tintStrong: t.warnTintStrong,
            border: t.warnBorder,
            ring: t.warnRing,
            fillHover: t.warnFillHover,
            fillPress: t.warnFillPress,
          );
          _expectTone(
            t,
            name: 'bad',
            hue: t.bad,
            fill: t.badFill,
            tint: t.badTint,
            tintStrong: t.badTintStrong,
            border: t.badBorder,
            ring: t.badRing,
            fillHover: t.badFillHover,
            fillPress: t.badFillPress,
          );
        }
      },
    );

    test('surface, row and scrim helpers', () {
      const l = MuxTokens.light;
      const d = MuxTokens.dark;
      expect(l.popEdge, l.l2);
      expect(d.popEdge, d.l2);
      expect(l.modalDim, Colors.black.withValues(alpha: 0.50));
      expect(d.modalDim, Colors.black.withValues(alpha: 0.55));
      expect(l.sheetScrim, l.t1.withValues(alpha: 0.08));
      expect(d.sheetScrim, Colors.black.withValues(alpha: 0.30));
      expect(l.glassFill, l.bg6.withValues(alpha: 0.64));
      expect(d.glassFill, d.bg6.withValues(alpha: 0.60));
      expect(l.glassBlurSigma, 24);
      expect(d.glassBlurSigma, 24);
      expect(l.selBg, const Color(0xFFFFFFFF));
      expect(d.selBg, d.fill3);
      expect(l.rowCur, l.fill3);
      expect(d.rowCur, d.fill3);
      expect(l.rowPress, Color.lerp(l.fill3, l.t1, 0.08));
      expect(d.rowPress, Color.lerp(d.fill3, d.t1, 0.08));
      expect(l.rowFocus, l.accentRing);
      expect(d.rowFocus, d.accentRing);
    });
  });

  group('typography', () {
    test('phone ladder uses bundled Geist at the contracted sizes', () {
      const t = MuxTokens.dark;
      final cases = <(TextStyle, double, double, FontWeight, double?, Color)>[
        (t.textPageTitle, 23, 27, FontWeight.w600, -0.62, t.t1),
        (t.textTitle, 17, 22, FontWeight.w600, -0.34, t.t1),
        (t.textBody, 17, 22, FontWeight.w400, -0.34, t.t1),
        (t.textSub, 15, 20, FontWeight.w500, -0.30, t.t1),
        (t.textMeta, 13, 18, FontWeight.w400, null, t.t3),
        (t.textSection, 13, 16, FontWeight.w500, null, t.t3),
        (t.textCap, 12, 16, FontWeight.w500, null, t.t3),
      ];
      for (final (style, size, line, weight, spacing, color) in cases) {
        expect(style.fontFamily, 'Geist');
        expect(style.fontSize, size);
        expect(style.height, line / size);
        expect(style.fontWeight, weight);
        expect(style.letterSpacing, spacing);
        expect(style.color, color);
      }
    });

    test('title carries the 550 variable weight and light uses light inks', () {
      const t = MuxTokens.light;
      final variations = t.textTitle.fontVariations!;
      expect(variations, hasLength(1));
      expect(variations.single.axis, 'wght');
      expect(variations.single.value, 550);
      expect(t.textTitle.color, t.t1);
      expect(t.textMeta.color, t.t3);
    });
  });

  group('copyWith and lerp', () {
    test('copyWith replaces only the supplied fields', () {
      const custom = Color(0xFF123456);
      final copy = MuxTokens.dark.copyWith(
        bg1: custom,
        accent: custom,
        brightness: Brightness.light,
      );
      expect(copy.bg1, custom);
      expect(copy.accent, custom);
      expect(copy.brightness, Brightness.light);
      expect(copy.bg2, MuxTokens.dark.bg2);
      expect(copy.t1, MuxTokens.dark.t1);
      expect(copy.l4, MuxTokens.dark.l4);
      expect(copy.ink, MuxTokens.dark.ink);
    });

    test('compares by value and hashes every field', () {
      final copy = MuxTokens.light.copyWith();
      expect(copy, MuxTokens.light);
      expect(copy.hashCode, MuxTokens.light.hashCode);
      expect(MuxTokens.light, isNot(MuxTokens.dark));
      expect(
        MuxTokens.dark.copyWith(t4: const Color(0xFF000001)),
        isNot(MuxTokens.dark),
      );
      expect(MuxTokens.dark == const Object(), isFalse);
    });

    test('lerp interpolates colours and switches brightness discretely', () {
      const l = MuxTokens.light;
      const d = MuxTokens.dark;
      final at0 = l.lerp(d, 0);
      final at1 = l.lerp(d, 1);
      final mid = l.lerp(d, 0.5);

      expect(at0.bg1, l.bg1);
      expect(at0.accent, l.accent);
      expect(at0.brightness, Brightness.light);
      expect(at1.bg1, d.bg1);
      expect(at1.accent, d.accent);
      expect(at1.brightness, Brightness.dark);
      expect(mid.bg1, Color.lerp(l.bg1, d.bg1, 0.5));
      expect(mid.accent, Color.lerp(l.accent, d.accent, 0.5));
      expect(mid.bg1, isNot(l.bg1));
      expect(mid.bg1, isNot(d.bg1));
      expect(l.lerp(d, 0.49).brightness, Brightness.light);
      expect(l.lerp(d, 0.5).brightness, Brightness.dark);
    });

    test('lerp with a missing extension returns this', () {
      final result = MuxTokens.dark.lerp(null, 0.5);
      expect(result.bg1, MuxTokens.dark.bg1);
      expect(result.accent, MuxTokens.dark.accent);
      expect(result.brightness, Brightness.dark);
    });
  });

  group('layout and motion constants', () {
    test('spacing, radii and sizes match the contract', () {
      expect(MuxSpacing.gapXs, 2);
      expect(MuxSpacing.gapSm, 6);
      expect(MuxSpacing.gapMd, 10);
      expect(MuxSpacing.gapLg, 16);
      expect(MuxSpacing.pagePad, 16);
      expect(MuxSpacing.cardIn, 12);
      expect(MuxSpacing.touchGap, 12);

      expect(MuxRadii.rChip, 6);
      expect(MuxRadii.rCtl, 8);
      expect(MuxRadii.rCard, 12);
      expect(MuxRadii.rPanel, 16);
      expect(MuxRadii.sheetFloatR, 20);
      expect(MuxRadii.sheetLargeR, 12);
      expect(MuxRadii.pillR, 28);

      expect(MuxSizes.row, 44);
      expect(MuxSizes.rowLg, 56);
      expect(MuxSizes.ctlH, 44);
      expect(MuxSizes.topBar, 52);
      expect(MuxSizes.topBarSlim, 44);
      expect(MuxSizes.keyRow, 48);
      expect(MuxSizes.keyRowCustom, 96);
      expect(MuxSizes.bottomNav, 56);
      expect(MuxSizes.bottomNavMax, 64);
      expect(MuxSizes.pillH, 56);
      expect(MuxSizes.pillClear, 84);
      expect(MuxSizes.grabberW, 36);
      expect(MuxSizes.grabberH, 5);
      expect(MuxSizes.sheetInset, 8);
    });

    test('motion curves and durations match the contract', () {
      expect(MuxMotion.ease.a, 0.2);
      expect(MuxMotion.ease.b, 0.7);
      expect(MuxMotion.ease.c, 0.2);
      expect(MuxMotion.ease.d, 1);
      expect(MuxMotion.out.a, 0.16);
      expect(MuxMotion.out.b, 1);
      expect(MuxMotion.out.c, 0.3);
      expect(MuxMotion.out.d, 1);
      expect(MuxMotion.pressFade, const Duration(milliseconds: 300));
      expect(MuxMotion.buttonDip, const Duration(milliseconds: 100));
      expect(MuxMotion.leavePop, const Duration(milliseconds: 120));
      expect(MuxMotion.leaveModal, const Duration(milliseconds: 140));
      expect(MuxMotion.leaveSheet, const Duration(milliseconds: 180));
      expect(MuxMotion.pagePush, const Duration(milliseconds: 200));
      expect(MuxMotion.themeSwitch, const Duration(milliseconds: 260));
      expect(MuxMotion.springDuration, const Duration(milliseconds: 500));
      expect(MuxMotion.springSnapDuration, const Duration(milliseconds: 500));
    });
  });

  group('context lookup', () {
    testWidgets('context.mux and MuxContext.of resolve the installed tokens', (
      tester,
    ) async {
      late MuxTokens fromExtension;
      late MuxTokens fromStatic;

      await tester.pumpWidget(
        Theme(
          data: ThemeData(extensions: const [MuxTokens.dark]),
          child: Builder(
            builder: (context) {
              fromExtension = context.mux;
              fromStatic = MuxContext.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(fromExtension, same(MuxTokens.dark));
      expect(fromStatic, same(MuxTokens.dark));
    });

    testWidgets('bare MaterialApp falls back to light tokens', (tester) async {
      late MuxTokens fromExtension;
      late MuxTokens fromStatic;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              fromExtension = context.mux;
              fromStatic = MuxContext.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(fromExtension, same(MuxTokens.light));
      expect(fromStatic, same(MuxTokens.light));
    });

    testWidgets('bare dark ThemeData falls back to dark tokens', (
      tester,
    ) async {
      late MuxTokens fromExtension;
      late MuxTokens fromStatic;

      await tester.pumpWidget(
        Theme(
          data: ThemeData(brightness: Brightness.dark),
          child: Builder(
            builder: (context) {
              fromExtension = context.mux;
              fromStatic = MuxContext.of(context);
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      expect(fromExtension, same(MuxTokens.dark));
      expect(fromStatic, same(MuxTokens.dark));
    });
  });
}
