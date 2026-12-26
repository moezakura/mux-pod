import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/mux_tokens.dart';

enum MuxTone { ok, warn, bad, live, accent, muted }

extension MuxToneColors on MuxTokens {
  Color toneHue(MuxTone tone) => switch (tone) {
    MuxTone.ok => ok,
    MuxTone.warn => warn,
    MuxTone.bad => bad,
    MuxTone.live => live,
    MuxTone.accent => accent,
    MuxTone.muted => t3,
  };

  Color toneInk(MuxTone tone) => switch (tone) {
    MuxTone.ok => okInk,
    MuxTone.warn => warnInk,
    MuxTone.bad => badInk,
    MuxTone.live => liveInk,
    MuxTone.accent => accentInk,
    MuxTone.muted => t2,
  };

  Color toneFill(MuxTone tone) => switch (tone) {
    MuxTone.ok => okFill,
    MuxTone.warn => warnFill,
    MuxTone.bad => badFill,
    MuxTone.live => liveFill,
    MuxTone.accent => accentFill,
    MuxTone.muted => fill3,
  };

  Color toneTint(MuxTone tone, {bool strong = false}) => switch (tone) {
    MuxTone.ok => strong ? okTintStrong : okTint,
    MuxTone.warn => strong ? warnTintStrong : warnTint,
    MuxTone.bad => strong ? badTintStrong : badTint,
    MuxTone.live => strong ? liveTintStrong : liveTint,
    MuxTone.accent => strong ? accentTintStrong : accentTint,
    MuxTone.muted => strong ? fill3 : fill2,
  };

  Color toneBorder(MuxTone tone) => switch (tone) {
    MuxTone.ok => okBorder,
    MuxTone.warn => warnBorder,
    MuxTone.bad => badBorder,
    MuxTone.live => liveBorder,
    MuxTone.accent => accentBorder,
    MuxTone.muted => t4,
  };

  Color toneRing(MuxTone tone) => switch (tone) {
    MuxTone.ok => okRing,
    MuxTone.warn => warnRing,
    MuxTone.bad => badRing,
    MuxTone.live => liveRing,
    MuxTone.accent => accentRing,
    MuxTone.muted => t4,
  };
}

double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

final Expando<Map<MuxTone, Color>> _statusDotColors =
    Expando<Map<MuxTone, Color>>('statusDotColors');

Map<MuxTone, Color> _buildStatusDotColors(MuxTokens tokens) {
  final darkest = [
    tokens.bg1,
    tokens.bg2,
    tokens.bg3,
    tokens.bg4,
    tokens.bg5,
    tokens.bg6,
  ].reduce((a, b) => a.computeLuminance() <= b.computeLuminance() ? a : b);
  return {
    for (final tone in MuxTone.values)
      tone: _contrastRatio(tokens.toneHue(tone), darkest) >= 3
          ? tokens.toneHue(tone)
          : tokens.toneInk(tone),
  };
}

Color _statusDotColor(MuxTokens tokens, MuxTone tone) {
  final colors = _statusDotColors[tokens] ??= _buildStatusDotColors(tokens);
  return colors[tone]!;
}

class MuxStatusDot extends StatelessWidget {
  const MuxStatusDot({
    super.key,
    required this.tone,
    this.size = 6,
    this.semanticLabel,
  });

  final MuxTone tone;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final dot = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _statusDotColor(tokens, tone),
        shape: BoxShape.circle,
      ),
    );
    if (semanticLabel == null) return dot;
    return Semantics(label: semanticLabel, child: dot);
  }
}

class MuxBadge extends StatelessWidget {
  const MuxBadge({
    super.key,
    required this.label,
    this.tone = MuxTone.muted,
    this.icon,
  });

  final String label;
  final MuxTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final ink = tokens.toneInk(tone);
    final outline =
        tone == MuxTone.live && tokens.brightness == Brightness.dark;
    return Semantics(
      label: label,
      child: ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: 20),
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: outline ? Colors.transparent : tokens.toneTint(tone),
            border: outline ? Border.all(color: tokens.toneBorder(tone)) : null,
            borderRadius: BorderRadius.circular(MuxRadii.rChip),
          ),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final text = Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tokens.textCap.copyWith(
                    color: ink,
                    fontFeatures: const [ui.FontFeature.tabularFigures()],
                  ),
                );
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 13, color: ink),
                      const SizedBox(width: 4),
                    ],
                    if (constraints.hasBoundedWidth)
                      Flexible(child: text)
                    else
                      text,
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
