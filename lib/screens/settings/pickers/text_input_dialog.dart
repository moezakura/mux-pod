import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../widgets/mux_button.dart';
import '../../../widgets/mux_sheet.dart';
import '../../../widgets/mux_text_field.dart';

/// テキスト入力ダイアログ（任意文字列）。
Future<void> showTextInputDialog(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required String currentValue,
  String? hint,
  required void Function(String) onSave,
}) async {
  await showMuxSheet<void>(
    context,
    builder: (_, sheetController) => _TextInputSheet(
      title: title,
      initialValue: currentValue,
      hint: hint,
      onClose: sheetController.close,
      onSubmit: (text) {
        onSave(text);
        return null;
      },
    ),
  );
}

/// 数値入力ダイアログ。
Future<void> showNumberInputDialog(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required int currentValue,
  required void Function(int) onSave,
}) async {
  final l10n = context.l10n;
  await showMuxSheet<void>(
    context,
    builder: (_, sheetController) => _TextInputSheet(
      title: title,
      initialValue: currentValue.toString(),
      numeric: true,
      onClose: sheetController.close,
      onSubmit: (text) {
        final value = int.tryParse(text);
        if (value == null) return l10n.connPortInvalid;
        onSave(value);
        return null;
      },
    ),
  );
}

class _TextInputSheet extends StatefulWidget {
  const _TextInputSheet({
    required this.title,
    required this.initialValue,
    required this.onClose,
    required this.onSubmit,
    this.hint,
    this.numeric = false,
  });

  final String title;
  final String initialValue;
  final String? hint;
  final bool numeric;
  final VoidCallback onClose;

  /// Returns a localized error message, or null once the value is accepted.
  final String? Function(String text) onSubmit;

  @override
  State<_TextInputSheet> createState() => _TextInputSheetState();
}

class _TextInputSheetState extends State<_TextInputSheet> {
  late final TextEditingController _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue)
      ..selection = TextSelection.collapsed(offset: widget.initialValue.length);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final error = widget.onSubmit(_controller.text.trim());
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MuxSheet(
      title: widget.title,
      showGrabber: false,
      scrollable: true,
      foot: Row(
        children: [
          Expanded(
            child: MuxButton(
              label: l10n.commonCancel,
              variant: MuxButtonVariant.quiet,
              onPressed: widget.onClose,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: MuxButton(
              label: l10n.commonSave,
              variant: MuxButtonVariant.primary,
              minHeight: 50,
              onPressed: _submit,
            ),
          ),
        ],
      ),
      child: MuxTextField(
        controller: _controller,
        hintText: widget.hint,
        autofocus: true,
        keyboardType: widget.numeric ? TextInputType.number : null,
        textInputAction: TextInputAction.done,
        inputFormatters: widget.numeric
            ? [FilteringTextInputFormatter.digitsOnly]
            : null,
        errorText: _error,
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
        onSubmitted: (_) => _submit(),
      ),
    );
  }
}
