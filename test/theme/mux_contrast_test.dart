import 'dart:ui' show Color;

import 'package:flutter_muxpod/theme/mux_tokens.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

Color _fill(Color ink, Color bg, double alpha) =>
    Color.alphaBlend(ink.withValues(alpha: alpha), bg);

void main() {
  for (final entry in {
    'light': MuxTokens.light,
    'dark': MuxTokens.dark,
    'amoled': MuxTokens.amoled,
  }.entries) {
    final name = entry.key;
    final t = entry.value;
    final fills = {'bg2': t.bg2, 'bg3': t.bg3, 'bg6': t.bg6};

    test('$name body and title inks meet 4.5:1 on all surfaces', () {
      for (final surface in [t.bg1, t.bg2, t.bg3, t.bg6]) {
        expect(_contrast(t.t1, surface), greaterThanOrEqualTo(4.5));
        expect(_contrast(t.t2, surface), greaterThanOrEqualTo(4.5));
      }
      for (final surface in [t.bg2, t.bg3, t.bg6]) {
        expect(
          _contrast(t.t3, surface),
          greaterThanOrEqualTo(4.5),
          reason: 'meta text t3 on $surface',
        );
      }
    });

    test('$name semantic inks and inverse text meet 4.5:1', () {
      for (final surface in [t.bg2, t.bg3, t.bg6]) {
        expect(_contrast(t.accentInk, surface), greaterThanOrEqualTo(4.5));
        expect(_contrast(t.badInk, surface), greaterThanOrEqualTo(4.5));
        expect(_contrast(t.okInk, surface), greaterThanOrEqualTo(4.5));
        expect(_contrast(t.warnInk, surface), greaterThanOrEqualTo(4.5));
        expect(_contrast(t.liveInk, surface), greaterThanOrEqualTo(4.5));
      }
      expect(_contrast(MuxTokens.onAccent, t.accentFill), greaterThan(4.5));
    });

    test('$name text on neutral plates meets 4.5:1', () {
      for (final entry in fills.entries) {
        final bg = entry.value;
        final fill2 = _fill(t.ink, bg, 0.06);
        final fill3 = _fill(t.ink, bg, 0.10);
        expect(
          _contrast(t.t1, fill2),
          greaterThanOrEqualTo(4.5),
          reason: 't1 on fill2 over ${entry.key}',
        );
        expect(
          _contrast(t.t2, fill2),
          greaterThanOrEqualTo(4.5),
          reason: 't2 on fill2 over ${entry.key}',
        );
        expect(
          _contrast(t.accentInk, fill2),
          greaterThanOrEqualTo(4.5),
          reason: 'accentInk on fill2 over ${entry.key}',
        );
        expect(
          _contrast(t.t1, fill3),
          greaterThanOrEqualTo(4.5),
          reason: 't1 on fill3 over ${entry.key}',
        );
      }
    });
  }
}
