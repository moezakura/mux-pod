import 'package:flutter/material.dart';

import '../theme/mux_tokens.dart';
import 'mux_badge.dart';
import 'mux_glass.dart';
import 'mux_press.dart';

class MuxToast extends StatelessWidget {
  const MuxToast({
    super.key,
    required this.message,
    this.tone = MuxTone.muted,
    this.icon,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final MuxTone tone;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final label = actionLabel;
    return Semantics(
      container: true,
      liveRegion: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: tokens.toneHue(tone)),
            const SizedBox(width: MuxSpacing.gapMd),
          ],
          Flexible(
            child: Text(
              message,
              style: tokens.textMeta.copyWith(color: tokens.t1),
            ),
          ),
          if (label != null) ...[
            const SizedBox(width: MuxSpacing.gapSm),
            MuxPress(
              onTap: onAction,
              borderRadius: MuxRadii.rCtl,
              semanticLabel: label,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: MuxSizes.ctlH,
                  minHeight: MuxSizes.ctlH,
                ),
                child: Center(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: MuxSpacing.gapSm,
                    ),
                    child: ExcludeSemantics(
                      child: Text(
                        label,
                        style: tokens.textMeta.copyWith(
                          color: tokens.accentInk,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

void showMuxToast(
  BuildContext context, {
  required String message,
  MuxTone tone = MuxTone.muted,
  IconData? icon,
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = const Duration(seconds: 4),
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  final tokens = context.mux;

  final radius = BorderRadius.circular(MuxRadii.rCard);
  late final ScaffoldFeatureController<SnackBar, SnackBarClosedReason>
  controller;
  messenger.clearSnackBars();
  controller = messenger.showSnackBar(
    SnackBar(
      content: MuxGlass(
        borderRadius: radius,
        border: Border.all(color: tokens.l1),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.shadow.withValues(
              alpha: tokens.brightness == Brightness.dark ? 0.45 : 0.16,
            ),
            blurStyle: BlurStyle.outer,
            blurRadius: 21,
            offset: const Offset(0, 8),
          ),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: MuxSpacing.gapMd,
          ),
          child: MuxToast(
            message: message,
            tone: tone,
            icon: icon,
            actionLabel: actionLabel,
            onAction: onAction == null
                ? null
                : () {
                    controller.close();
                    onAction();
                  },
          ),
        ),
      ),
      backgroundColor: Colors.transparent,
      elevation: 0,
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(
        MuxSpacing.gapLg,
        0,
        MuxSpacing.gapLg,
        MuxSpacing.gapLg,
      ),
      padding: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: radius),
      duration: duration,
      clipBehavior: Clip.antiAlias,
    ),
  );
}
