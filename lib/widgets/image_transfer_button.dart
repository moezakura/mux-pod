import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../l10n/l10n_ext.dart';
import '../providers/image_transfer_provider.dart';
import '../theme/mux_tokens.dart';
import '../widgets/mux_button.dart';
import '../widgets/mux_row.dart';
import '../widgets/mux_sheet.dart';

class ImageTransferButton extends ConsumerWidget {
  final VoidCallback? onTransferComplete;

  const ImageTransferButton({super.key, this.onTransferComplete});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.mux;
    final l10n = context.l10n;
    final transferState = ref.watch(imageTransferProvider);
    final phase = transferState.phase;
    final isUploading =
        phase == ImageTransferPhase.uploading ||
        phase == ImageTransferPhase.converting;
    final canStart = transferState.canPick || phase == ImageTransferPhase.error;

    return SizedBox.square(
      dimension: MuxSizes.ctlH,
      child: isUploading
          ? Semantics(
              label: l10n.imgTransferSendImage,
              child: ExcludeSemantics(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: CircularProgressIndicator(
                    value: transferState.uploadProgress > 0
                        ? transferState.uploadProgress.clamp(0.0, 1.0)
                        : null,
                    strokeWidth: 2,
                    color: tokens.accent,
                    backgroundColor: tokens.fill2,
                  ),
                ),
              ),
            )
          : MuxIconButton(
              onPressed: canStart
                  ? () => _showSourcePicker(context, ref)
                  : null,
              icon: _iconForPhase(phase),
              iconSize: 20,
              color: canStart
                  ? phase == ImageTransferPhase.error
                        ? tokens.bad
                        : phase == ImageTransferPhase.completed
                        ? tokens.ok
                        : tokens.t2
                  : null,
              tooltip: l10n.imgTransferSendImage,
            ),
    );
  }

  IconData _iconForPhase(ImageTransferPhase phase) {
    switch (phase) {
      case ImageTransferPhase.completed:
        return Icons.check_circle_outline;
      case ImageTransferPhase.error:
        return Icons.error_outline;
      default:
        return Icons.image_outlined;
    }
  }

  void _showSourcePicker(BuildContext context, WidgetRef ref) {
    showMuxSheet<void>(
      context,
      builder: (sheetContext, controller) => MuxSheet(
        title: sheetContext.l10n.imgTransferTitle,
        scrollable: false,
        child: MuxSection(
          showDivider: true,
          children: [
            MuxRow(
              leading: const Icon(Icons.photo_library),
              title: sheetContext.l10n.imgTransferGallery,
              onTap: () {
                controller.close();
                _pick(ref, ImageSource.gallery);
              },
            ),
            MuxRow(
              leading: const Icon(Icons.camera_alt),
              title: sheetContext.l10n.imgTransferCamera,
              onTap: () {
                controller.close();
                _pick(ref, ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _pick(WidgetRef ref, ImageSource source) {
    final notifier = ref.read(imageTransferProvider.notifier);
    if (ref.read(imageTransferProvider).phase == ImageTransferPhase.error) {
      notifier.reset();
    }
    notifier.pickImage(source);
  }
}
