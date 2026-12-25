import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_button.dart';
import '../../../widgets/mux_sheet.dart';
import '../release_info.dart';
import '../update_controller.dart';
import 'update_screen.dart';

/// Wraps the home screen: once per launch, runs the throttled automatic
/// check and offers the update if one is available. Purely additive — it
/// renders [child] unchanged.
class UpdateCheckGate extends ConsumerStatefulWidget {
  const UpdateCheckGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<UpdateCheckGate> createState() => _UpdateCheckGateState();
}

class _UpdateCheckGateState extends ConsumerState<UpdateCheckGate> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoCheck());
  }

  Future<void> _autoCheck() async {
    final release = await ref
        .read(updateControllerProvider.notifier)
        .autoCheckIfDue();
    if (release == null || !mounted) return;
    await _prompt(release);
  }

  Future<void> _prompt(ReleaseInfo release) async {
    final l10n = context.l10n;
    final choice = await showMuxSheet<_Choice>(
      context,
      builder: (sheetContext, controller) => MuxSheet(
        title: l10n.updaterDialogTitle,
        leadingIcon: Icons.system_update,
        foot: Wrap(
          alignment: WrapAlignment.end,
          spacing: MuxSpacing.gapSm,
          runSpacing: MuxSpacing.gapSm,
          children: [
            MuxButton(
              label: l10n.updaterSkipVersion,
              variant: MuxButtonVariant.quiet,
              onPressed: () => controller.close(_Choice.skip),
            ),
            MuxButton(
              label: l10n.updaterLater,
              variant: MuxButtonVariant.quiet,
              onPressed: () => controller.close(_Choice.later),
            ),
            MuxButton(
              label: l10n.updaterView,
              variant: MuxButtonVariant.primary,
              onPressed: () => controller.close(_Choice.view),
            ),
          ],
        ),
        child: Text(
          l10n.updaterAvailable(release.tag),
          style: sheetContext.mux.textBody,
        ),
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case _Choice.skip:
        await ref.read(updateControllerProvider.notifier).skip(release.tag);
      case _Choice.view:
        await Navigator.push(context, UpdateScreen.route());
      case _Choice.later || null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

enum _Choice { skip, later, view }
