import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_sheet.dart';
import '../../widgets/mux_text_field.dart';

/// 新規セッション/ワークスペース名入力ダイアログ
///
/// 元は接続一覧シェルの private `_NewSessionDialog`。接続カードの State
/// （`New Session` / `New Workspace` ボタン）からシートとして表示され、
/// 入力名を返す。
class NewSessionDialog extends StatefulWidget {
  final List<String> existingSessionNames;

  const NewSessionDialog({super.key, required this.existingSessionNames});

  @override
  State<NewSessionDialog> createState() => NewSessionDialogState();
}

class NewSessionDialogState extends State<NewSessionDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: _generateDefaultName());
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String _generateDefaultName() {
    int index = 1;
    while (widget.existingSessionNames.contains('session-$index')) {
      index++;
    }
    return 'session-$index';
  }

  String? _validateSessionName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return context.l10n.connSessionNameRequired;
    }
    if (!RegExp(r'^[a-zA-Z0-9_.-]+$').hasMatch(value)) {
      return context.l10n.connSessionNameInvalidChars;
    }
    if (widget.existingSessionNames.contains(value)) {
      return context.l10n.connSessionNameExists(value);
    }
    return null;
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.pop(context, _nameController.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MuxSheet(
      title: l10n.connNewSession,
      cancelLabel: l10n.connCancel,
      onCancel: () => Navigator.pop(context),
      foot: MuxButton(
        label: l10n.connCreate,
        variant: MuxButtonVariant.primary,
        expanded: true,
        minHeight: 50,
        onPressed: _submit,
      ),
      child: Form(
        key: _formKey,
        child: FormField<String>(
          initialValue: _nameController.text,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: _validateSessionName,
          builder: (field) => MuxTextField(
            controller: _nameController,
            label: l10n.connSessionNameLabel,
            hintText: 'session-1',
            autofocus: true,
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            errorText: field.errorText,
            onChanged: field.didChange,
            onSubmitted: (_) => _submit(),
          ),
        ),
      ),
    );
  }
}
