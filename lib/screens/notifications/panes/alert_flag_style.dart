import '../../../l10n/app_localizations.dart';
import '../../../services/tmux/tmux_models.dart';
import '../../../widgets/mux_badge.dart';

MuxTone alertFlagTone(TmuxWindowFlag? flag) {
  return switch (flag) {
    TmuxWindowFlag.bell => MuxTone.bad,
    TmuxWindowFlag.activity => MuxTone.warn,
    TmuxWindowFlag.silence => MuxTone.muted,
    _ => MuxTone.muted,
  };
}

String alertFlagLabel(AppLocalizations l10n, TmuxWindowFlag? flag) {
  return switch (flag) {
    TmuxWindowFlag.bell => l10n.notifFlagBell,
    TmuxWindowFlag.activity => l10n.notifFlagActivity,
    TmuxWindowFlag.silence => l10n.notifFlagSilence,
    _ => l10n.notifFlagAlert,
  };
}
