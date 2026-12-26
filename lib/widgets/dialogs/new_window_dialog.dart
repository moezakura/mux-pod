import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../mux_button.dart';
import '../mux_sheet.dart';
import '../mux_text_field.dart';

/// 新規ウィンドウ作成ダイアログの入力値
///
/// 未入力の項目は `null` になる。
class NewWindowRequest {
  final String? name;
  final String? command;

  const NewWindowRequest({this.name, this.command});
}

/// 新規ウィンドウ作成ダイアログ
class NewWindowDialog extends StatefulWidget {
  final List<String> existingWindowNames;

  const NewWindowDialog({super.key, required this.existingWindowNames});

  @override
  State<NewWindowDialog> createState() => _NewWindowDialogState();
}

class _NewWindowDialogState extends State<NewWindowDialog> {
  final _nameController = TextEditingController();
  final _commandController = TextEditingController();
  final _commandFocusNode = FocusNode();
  String? _nameError;

  @override
  void dispose() {
    _nameController.dispose();
    _commandController.dispose();
    _commandFocusNode.dispose();
    super.dispose();
  }

  String? _validateWindowName(String? value) {
    final l10n = context.l10n;
    if (value == null || value.isEmpty) {
      return null; // 空入力はtmuxデフォルト名で許容
    }
    if (value.length > 50) {
      return l10n.newWindowNameTooLong;
    }
    if (!RegExp(r'^[a-zA-Z0-9_-]+$').hasMatch(value)) {
      return l10n.newWindowNameChars;
    }
    if (widget.existingWindowNames.contains(value)) {
      return l10n.newWindowNameExists(value);
    }
    return null;
  }

  String? _nullIfEmpty(String value) {
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  void _submit() {
    final error = _validateWindowName(_nameController.text);
    setState(() => _nameError = error);
    if (error != null) return;
    Navigator.pop(
      context,
      NewWindowRequest(
        name: _nullIfEmpty(_nameController.text),
        command: _nullIfEmpty(_commandController.text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MuxSheet(
      title: l10n.newWindowTitle,
      foot: Row(
        children: [
          Expanded(
            child: MuxButton(
              label: l10n.newWindowCancel,
              variant: MuxButtonVariant.quiet,
              expanded: true,
              minHeight: 50,
              onPressed: () => Navigator.pop(context),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: MuxButton(
              label: l10n.newWindowCreate,
              variant: MuxButtonVariant.primary,
              expanded: true,
              minHeight: 50,
              onPressed: _submit,
            ),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MuxTextField(
            controller: _nameController,
            label: l10n.newWindowNameLabel,
            hintText: l10n.newWindowNameHint,
            errorText: _nameError,
            autofocus: true,
            maxLength: 50,
            maxLines: 1,
            textInputAction: TextInputAction.next,
            onChanged: (_) {
              if (_nameError != null) setState(() => _nameError = null);
            },
            onSubmitted: (_) => _commandFocusNode.requestFocus(),
          ),
          const SizedBox(height: 12),
          MuxTextField(
            controller: _commandController,
            focusNode: _commandFocusNode,
            label: l10n.newWindowCommandLabel,
            hintText: l10n.newWindowCommandHint,
            maxLines: 1,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
          ),
        ],
      ),
    );
  }
}
