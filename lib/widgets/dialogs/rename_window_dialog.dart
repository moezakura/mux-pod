import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../mux_button.dart';
import '../mux_sheet.dart';
import '../mux_text_field.dart';

/// ウィンドウ名変更ダイアログ
class RenameWindowDialog extends StatefulWidget {
  final String currentName;
  final List<String> otherWindowNames;

  const RenameWindowDialog({
    super.key,
    required this.currentName,
    required this.otherWindowNames,
  });

  @override
  State<RenameWindowDialog> createState() => _RenameWindowDialogState();
}

class _RenameWindowDialogState extends State<RenameWindowDialog> {
  late final TextEditingController _nameController;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.currentName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String? _validateWindowName(String? value) {
    final l10n = context.l10n;
    if (value == null || value.isEmpty) {
      return l10n.renameWindowCannotBeEmpty;
    }
    if (value.length > 50) {
      return l10n.renameWindowTooLong;
    }
    if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(value)) {
      return l10n.renameWindowChars;
    }
    if (widget.otherWindowNames.contains(value)) {
      return l10n.renameWindowExists(value);
    }
    return null;
  }

  void _submit() {
    final error = _validateWindowName(_nameController.text);
    setState(() => _nameError = error);
    if (error != null) return;
    Navigator.pop(context, _nameController.text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MuxSheet(
      title: l10n.renameWindowTitle,
      foot: Row(
        children: [
          Expanded(
            child: MuxButton(
              label: l10n.renameWindowCancel,
              variant: MuxButtonVariant.quiet,
              expanded: true,
              minHeight: 50,
              onPressed: () => Navigator.pop(context),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: MuxButton(
              label: l10n.renameWindowConfirm,
              variant: MuxButtonVariant.primary,
              expanded: true,
              minHeight: 50,
              onPressed: _submit,
            ),
          ),
        ],
      ),
      child: MuxTextField(
        controller: _nameController,
        label: l10n.renameWindowNameLabel,
        errorText: _nameError,
        autofocus: true,
        maxLength: 50,
        onChanged: (_) {
          if (_nameError != null) setState(() => _nameError = null);
        },
        onSubmitted: (_) => _submit(),
      ),
    );
  }
}
