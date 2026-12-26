import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../widgets/mux_badge.dart';
import '../../../widgets/mux_row.dart';
import '../update_controller.dart';
import 'update_screen.dart';

/// Entry point to the updater for the settings "About" category.
/// Renders nothing on platforms without APK updates.
class UpdateSettingsTile extends ConsumerWidget {
  const UpdateSettingsTile({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(updateControllerProvider);
    if (state.phase == UpdatePhase.unsupported) return const SizedBox.shrink();

    final l10n = context.l10n;
    final tag = state.release?.tag ?? '';
    final hasUpdate = const {
      UpdatePhase.available,
      UpdatePhase.downloading,
      UpdatePhase.verifying,
      UpdatePhase.ready,
      UpdatePhase.installing,
    }.contains(state.phase);
    final failed = state.phase == UpdatePhase.failed;
    final subtitle = failed
        ? l10n.updaterFailed
        : hasUpdate
        ? l10n.updaterAvailable(tag)
        : l10n.updaterCheckNow;

    return MuxRow(
      leading: Stack(
        clipBehavior: Clip.none,
        children: [
          const Icon(Icons.system_update),
          if (hasUpdate || failed)
            Positioned(
              top: -2,
              right: -2,
              child: MuxStatusDot(tone: failed ? MuxTone.bad : MuxTone.accent),
            ),
        ],
      ),
      title: l10n.updaterTitle,
      subtitle: subtitle,
      showChevron: true,
      onTap: () => Navigator.push(
        context,
        UpdateScreen.route(backLabel: l10n.settingsCategoryAbout),
      ),
    );
  }
}
