import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../services/tmux/tmux_models.dart';
import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_badge.dart';

IconData alertFlagIcon(TmuxWindowFlag? flag) {
  return switch (flag) {
    TmuxWindowFlag.bell => Icons.notifications_active,
    TmuxWindowFlag.activity => Icons.trending_up,
    TmuxWindowFlag.silence => Icons.notifications_off,
    _ => Icons.notifications_outlined,
  };
}

MuxTone alertFlagTone(TmuxWindowFlag? flag) {
  return switch (flag) {
    TmuxWindowFlag.bell => MuxTone.bad,
    TmuxWindowFlag.activity => MuxTone.warn,
    TmuxWindowFlag.silence => MuxTone.muted,
    _ => MuxTone.muted,
  };
}

Color alertFlagIconColor(MuxTokens tokens, TmuxWindowFlag? flag) {
  return tokens.toneInk(alertFlagTone(flag));
}

Color alertFlagBackgroundColor(MuxTokens tokens, TmuxWindowFlag? flag) {
  return tokens.toneTint(alertFlagTone(flag));
}

Color alertFlagBorderColor(MuxTokens tokens, TmuxWindowFlag? flag) {
  return tokens.toneBorder(alertFlagTone(flag));
}

String alertFlagLabel(AppLocalizations l10n, TmuxWindowFlag? flag) {
  return switch (flag) {
    TmuxWindowFlag.bell => l10n.notifFlagBell,
    TmuxWindowFlag.activity => l10n.notifFlagActivity,
    TmuxWindowFlag.silence => l10n.notifFlagSilence,
    _ => l10n.notifFlagAlert,
  };
}
