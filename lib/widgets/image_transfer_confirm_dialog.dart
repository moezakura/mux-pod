import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../l10n/l10n_ext.dart';
import '../providers/settings_provider.dart';
import '../theme/mux_tokens.dart';
import 'mux_button.dart';
import 'mux_press.dart';
import 'mux_sheet.dart';
import 'mux_switch.dart';
import 'mux_text_field.dart';

/// リサイズプリセット
enum ImageResizePreset {
  original,
  small,
  medium,
  large,
  custom;

  /// 長辺の最大ピクセル数（original/customは0）
  int get maxLongSide {
    switch (this) {
      case original:
        return 0;
      case small:
        return 480;
      case medium:
        return 1080;
      case large:
        return 1920;
      case custom:
        return 0;
    }
  }

  static ImageResizePreset fromString(String value) {
    switch (value) {
      case 'small':
        return small;
      case 'medium':
        return medium;
      case 'large':
        return large;
      case 'custom':
        return custom;
      default:
        return original;
    }
  }
}

/// 確認ダイアログの戻り値（全設定のオーバーライド値を含む）
class ImageTransferOptions {
  final String remotePath;
  final String outputFormat;
  final int jpegQuality;
  final ImageResizePreset resizePreset;
  final int customMaxWidth;
  final int customMaxHeight;
  final String pathFormat;
  final bool autoEnter;
  final bool bracketedPaste;

  const ImageTransferOptions({
    required this.remotePath,
    required this.outputFormat,
    required this.jpegQuality,
    required this.resizePreset,
    required this.customMaxWidth,
    required this.customMaxHeight,
    required this.pathFormat,
    required this.autoEnter,
    required this.bracketedPaste,
  });

  /// リサイズが必要か
  bool get needsResize => resizePreset != ImageResizePreset.original;

  /// 実効最大幅
  int get effectiveMaxWidth {
    if (resizePreset == ImageResizePreset.custom) return customMaxWidth;
    return resizePreset.maxLongSide;
  }

  /// 実効最大高さ
  int get effectiveMaxHeight {
    if (resizePreset == ImageResizePreset.custom) return customMaxHeight;
    return resizePreset.maxLongSide;
  }
}

/// 画像転送確認ダイアログ
///
/// 設定画面のデフォルト値を初期値として表示し、
/// 今回のアップロードだけに適用する一時的なオーバーライドが可能。
class ImageTransferConfirmDialog extends StatefulWidget {
  final String remotePath;
  final Uint8List imageBytes;
  final String? imageName;
  final AppSettings settings;

  const ImageTransferConfirmDialog({
    super.key,
    required this.remotePath,
    required this.imageBytes,
    this.imageName,
    required this.settings,
  });

  static Future<ImageTransferOptions?> show(
    BuildContext context, {
    required String remotePath,
    required Uint8List imageBytes,
    String? imageName,
    required AppSettings settings,
  }) {
    return showMuxSheet<ImageTransferOptions>(
      context,
      initialDetent: MuxSheetDetent.large,
      builder: (_, _) => ImageTransferConfirmDialog(
        remotePath: remotePath,
        imageBytes: imageBytes,
        imageName: imageName,
        settings: settings,
      ),
    );
  }

  @override
  State<ImageTransferConfirmDialog> createState() =>
      _ImageTransferConfirmDialogState();
}

class _ImageTransferConfirmDialogState
    extends State<ImageTransferConfirmDialog> {
  late final TextEditingController _pathController;
  late final TextEditingController _pathFormatController;
  late final TextEditingController _maxWidthController;
  late final TextEditingController _maxHeightController;

  late String _outputFormat;
  late int _jpegQuality;
  late ImageResizePreset _resizePreset;
  late bool _autoEnter;
  late bool _bracketedPaste;
  bool _advancedExpanded = false;

  @override
  void initState() {
    super.initState();
    final s = widget.settings;
    _pathController = TextEditingController(text: widget.remotePath);
    _pathFormatController = TextEditingController(text: s.imagePathFormat);
    _maxWidthController = TextEditingController(
      text: s.imageMaxWidth.toString(),
    );
    _maxHeightController = TextEditingController(
      text: s.imageMaxHeight.toString(),
    );
    _outputFormat = s.imageOutputFormat;
    _jpegQuality = s.imageJpegQuality;
    _resizePreset = ImageResizePreset.fromString(s.imageResizePreset);
    _autoEnter = s.imageAutoEnter;
    _bracketedPaste = s.imageBracketedPaste;
  }

  @override
  void dispose() {
    _pathController.dispose();
    _pathFormatController.dispose();
    _maxWidthController.dispose();
    _maxHeightController.dispose();
    super.dispose();
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  ImageTransferOptions _buildOptions() {
    return ImageTransferOptions(
      remotePath: _pathController.text.trim(),
      outputFormat: _outputFormat,
      jpegQuality: _jpegQuality,
      resizePreset: _resizePreset,
      customMaxWidth: int.tryParse(_maxWidthController.text) ?? 1920,
      customMaxHeight: int.tryParse(_maxHeightController.text) ?? 1080,
      pathFormat: _pathFormatController.text.trim(),
      autoEnter: _autoEnter,
      bracketedPaste: _bracketedPaste,
    );
  }

  void _submit() {
    final path = _pathController.text.trim();
    if (path.isNotEmpty) {
      Navigator.of(context, rootNavigator: true).pop(_buildOptions());
    }
  }

  void _cancel() {
    Navigator.of(context, rootNavigator: true).pop();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final l10n = context.l10n;
    return MuxSheet(
      title: l10n.imgTransferTitle,
      foot: Row(
        children: [
          Expanded(
            child: MuxButton(
              label: l10n.imgTransferCancel,
              variant: MuxButtonVariant.quiet,
              onPressed: _cancel,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: MuxButton(
              label: l10n.imgTransferUpload,
              variant: MuxButtonVariant.primary,
              minHeight: 50,
              onPressed: _submit,
            ),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(MuxRadii.rCtl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 100),
              child: Image.memory(
                widget.imageBytes,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => SizedBox(
                  height: 100,
                  child: Center(
                    child: Icon(Icons.broken_image, size: 48, color: tokens.t3),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: MuxSpacing.gapSm),
          Row(
            children: [
              if (widget.imageName != null)
                Expanded(
                  child: Text(
                    widget.imageName!,
                    style: tokens.textMeta,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              Text(
                _formatSize(widget.imageBytes.length),
                style: tokens.textMeta.copyWith(color: tokens.t3),
              ),
            ],
          ),
          const SizedBox(height: MuxSpacing.gapLg),
          _label(context, l10n.imgTransferFormatLabel),
          const SizedBox(height: 4),
          SegmentedButton<String>(
            segments: [
              ButtonSegment(
                value: 'original',
                label: Text(l10n.imgTransferFormatOriginal),
              ),
              const ButtonSegment(value: 'png', label: Text('PNG')),
              const ButtonSegment(value: 'jpeg', label: Text('JPEG')),
            ],
            selected: {_outputFormat},
            onSelectionChanged: (v) => setState(() => _outputFormat = v.first),
            showSelectedIcon: false,
            style: ButtonStyle(
              visualDensity: VisualDensity.compact,
              textStyle: WidgetStatePropertyAll(tokens.textCap),
            ),
          ),
          const SizedBox(height: 12),
          _label(context, l10n.imgTransferResizeLabel),
          const SizedBox(height: 4),
          SegmentedButton<ImageResizePreset>(
            segments: [
              ButtonSegment(
                value: ImageResizePreset.original,
                label: Text(l10n.imgTransferFormatOriginal),
              ),
              ButtonSegment(
                value: ImageResizePreset.small,
                label: Text(l10n.imgTransferSizeSmall),
              ),
              ButtonSegment(
                value: ImageResizePreset.medium,
                label: Text(l10n.imgTransferSizeMedium),
              ),
              ButtonSegment(
                value: ImageResizePreset.large,
                label: Text(l10n.imgTransferSizeLarge),
              ),
            ],
            selected: {
              _resizePreset == ImageResizePreset.custom
                  ? ImageResizePreset.original
                  : _resizePreset,
            },
            onSelectionChanged: (v) => setState(() => _resizePreset = v.first),
            showSelectedIcon: false,
            style: ButtonStyle(
              visualDensity: VisualDensity.compact,
              textStyle: WidgetStatePropertyAll(tokens.textCap),
            ),
          ),
          const SizedBox(height: 12),
          _switchRow(
            context,
            title: l10n.imgTransferBracketedPaste,
            value: _bracketedPaste,
            onChanged: (v) => setState(() => _bracketedPaste = v),
          ),
          MuxPress(
            dip: true,
            borderRadius: MuxRadii.rCtl,
            onTap: () => setState(() => _advancedExpanded = !_advancedExpanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.imgTransferAdvanced,
                      style: tokens.textSub.copyWith(color: tokens.t2),
                    ),
                  ),
                  Icon(
                    _advancedExpanded ? Icons.expand_less : Icons.expand_more,
                    color: tokens.t3,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          if (_advancedExpanded) ...[
            _label(context, l10n.imgTransferRemotePath),
            const SizedBox(height: 4),
            _textField(_pathController),
            const SizedBox(height: 12),
            _label(context, l10n.imgTransferPathFormat),
            const SizedBox(height: 2),
            Text(
              l10n.imgTransferPathFormatHint('path'),
              style: tokens.textMeta.copyWith(color: tokens.t3, fontSize: 11),
            ),
            const SizedBox(height: 4),
            _textField(_pathFormatController),
            const SizedBox(height: 12),
            if (_outputFormat == 'jpeg') ...[
              Row(
                children: [
                  Expanded(child: _label(context, l10n.imgTransferJpegQuality)),
                  Text('$_jpegQuality%', style: tokens.textMeta),
                ],
              ),
              Slider(
                value: _jpegQuality.toDouble(),
                min: 1,
                max: 100,
                activeColor: tokens.accent,
                inactiveColor: tokens.fill3,
                onChanged: (v) => setState(() => _jpegQuality = v.round()),
              ),
              const SizedBox(height: 8),
            ],
            _label(context, l10n.imgTransferCustomSize),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: _numberField(
                    _maxWidthController,
                    l10n.imgTransferWidth,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text('x', style: tokens.textSub),
                ),
                Expanded(
                  child: _numberField(
                    _maxHeightController,
                    l10n.imgTransferHeight,
                  ),
                ),
                const SizedBox(width: 8),
                MuxButton(
                  label: l10n.imgTransferApply,
                  variant: _resizePreset == ImageResizePreset.custom
                      ? MuxButtonVariant.primary
                      : MuxButtonVariant.quiet,
                  onPressed: () =>
                      setState(() => _resizePreset = ImageResizePreset.custom),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _switchRow(
              context,
              title: l10n.imgTransferAutoEnter,
              subtitle: l10n.imgTransferAutoEnterSubtitle,
              value: _autoEnter,
              onChanged: (v) => setState(() => _autoEnter = v),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  Widget _label(BuildContext context, String text) {
    return Text(
      text,
      style: context.mux.textSub.copyWith(fontWeight: FontWeight.w500),
    );
  }

  Widget _switchRow(
    BuildContext context, {
    required String title,
    String? subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final tokens = context.mux;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: tokens.textSub.copyWith(color: tokens.t1)),
                if (subtitle != null)
                  Text(
                    subtitle,
                    style: tokens.textMeta.copyWith(color: tokens.t3),
                  ),
              ],
            ),
          ),
          const SizedBox(width: MuxSpacing.gapMd),
          MuxSwitch(value: value, onChanged: onChanged, semanticLabel: title),
        ],
      ),
    );
  }

  Widget _textField(TextEditingController controller) {
    return MuxTextField(
      controller: controller,
      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    );
  }

  Widget _numberField(TextEditingController controller, String hint) {
    return MuxTextField(
      controller: controller,
      keyboardType: TextInputType.number,
      hintText: hint,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
    );
  }
}
