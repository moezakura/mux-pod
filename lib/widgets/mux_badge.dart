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
    final dot = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: context.mux.toneHue(tone),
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
    return Semantics(
      label: label,
      child: ExcludeSemantics(
        child: Container(
          height: 20,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: tokens.toneTint(tone),
            borderRadius: BorderRadius.circular(MuxRadii.rChip),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 13, color: ink),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                maxLines: 1,
                style: tokens.textCap.copyWith(
                  color: ink,
                  fontFeatures: const [ui.FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
