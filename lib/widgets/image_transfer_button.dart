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
    final transferState = ref.watch(imageTransferProvider);
    final isUploading =
        transferState.phase == ImageTransferPhase.uploading ||
        transferState.phase == ImageTransferPhase.converting;
    final isIdle = transferState.canPick;
    final iconColor = isIdle
        ? tokens.t2
        : transferState.phase == ImageTransferPhase.error
        ? tokens.bad
        : tokens.ok;

    return SizedBox(
      width: 36,
      height: 36,
      child: isUploading
          ? Padding(
              padding: const EdgeInsets.all(8.0),
              child: CircularProgressIndicator(
                value: transferState.uploadProgress > 0
                    ? transferState.uploadProgress
                    : null,
                strokeWidth: 2.0,
                color: tokens.accent,
              ),
            )
          : MuxIconButton(
              onPressed: isIdle ? () => _showSourcePicker(context, ref) : null,
              icon: _iconForPhase(transferState.phase),
              iconSize: 20,
              size: 36,
              color: iconColor,
              tooltip: context.l10n.imgTransferSendImage,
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
        scrollable: false,
        child: MuxSection(
          showDivider: true,
          children: [
            MuxRow(
              leading: const Icon(Icons.photo_library),
              title: sheetContext.l10n.imgTransferGallery,
              onTap: () {
                controller.close();
                ref
                    .read(imageTransferProvider.notifier)
                    .pickImage(ImageSource.gallery);
              },
            ),
            MuxRow(
              leading: const Icon(Icons.camera_alt),
              title: sheetContext.l10n.imgTransferCamera,
              onTap: () {
                controller.close();
                ref
                    .read(imageTransferProvider.notifier)
                    .pickImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }
}
