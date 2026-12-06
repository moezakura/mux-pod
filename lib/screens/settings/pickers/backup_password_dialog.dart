import 'package:flutter/material.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../services/backup/backup_codec.dart';

/// Asks for a backup password. With [isNewPassword] it explains the
/// consequences, enforces a minimum length and requires confirmation.
class BackupPasswordDialog extends StatefulWidget {
  const BackupPasswordDialog({
    super.key,
    required this.isNewPassword,
    this.errorText,
  });

  final bool isNewPassword;

  /// Why the previous attempt failed.
  final String? errorText;

  @override
  State<BackupPasswordDialog> createState() => _BackupPasswordDialogState();
}

class _BackupPasswordDialogState extends State<BackupPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      Navigator.pop(context, _password.text);
    }
  }

  Widget _field(
    TextEditingController controller,
    String label,
    String? Function(String) validate, {
    bool autofocus = false,
  }) => TextFormField(
    controller: controller,
    autofocus: autofocus,
    obscureText: _obscure,
    autocorrect: false,
    enableSuggestions: false,
    decoration: InputDecoration(
      labelText: label,
      suffixIcon: IconButton(
        icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off),
        onPressed: () => setState(() => _obscure = !_obscure),
      ),
    ),
    validator: (value) => validate(value ?? ''),
    onFieldSubmitted: (_) => _submit(),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final error = widget.errorText;
    return AlertDialog(
      title: Text(l10n.backupPassword),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.isNewPassword) ...[
                Text(l10n.backupPasswordWarning),
                const SizedBox(height: 12),
              ],
              if (error != null) ...[
                Text(
                  error,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
                const SizedBox(height: 12),
              ],
              _field(_password, l10n.backupPassword, (value) {
                final tooShort =
                    widget.isNewPassword &&
                    value.length < BackupCodec.minPasswordLength;
                if (tooShort || value.isEmpty) {
                  return l10n.backupPasswordTooShort(
                    widget.isNewPassword ? BackupCodec.minPasswordLength : 1,
                  );
                }
                return null;
              }, autofocus: true),
              if (widget.isNewPassword) ...[
                const SizedBox(height: 8),
                _field(
                  _confirm,
                  l10n.backupConfirmPassword,
                  (value) => value == _password.text
                      ? null
                      : l10n.backupPasswordMismatch,
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.connCancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(
            widget.isNewPassword
                ? l10n.backupExportAction
                : l10n.backupDecryptAction,
          ),
        ),
      ],
    );
  }
}
