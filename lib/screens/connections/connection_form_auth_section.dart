import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/key_provider.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_button.dart';
import 'connection_form_components.dart';

class ConnectionAuthSection extends StatelessWidget {
  const ConnectionAuthSection({
    super.key,
    required this.keysState,
    required this.isEditing,
    required this.authMethod,
    required this.selectedKeyId,
    required this.obscurePassword,
    required this.passwordController,
    required this.onAuthMethodChanged,
    required this.onObscurePasswordChanged,
    required this.onKeySelected,
  });

  final KeysState keysState;
  final bool isEditing;
  final String authMethod;
  final String? selectedKeyId;
  final bool obscurePassword;
  final TextEditingController passwordController;
  final ValueChanged<String> onAuthMethodChanged;
  final VoidCallback onObscurePasswordChanged;
  final ValueChanged<String?> onKeySelected;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConnectionSectionHeader(title: l10n.connSectionAuth),
        Container(
          decoration: BoxDecoration(
            color: tokens.bg3,
            borderRadius: BorderRadius.circular(MuxRadii.rPanel),
            border: Border.all(color: tokens.l1),
          ),
          padding: const EdgeInsets.all(MuxSpacing.gapLg),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: MuxButton(
                      label: l10n.connAuthPassword,
                      variant: authMethod == 'password'
                          ? MuxButtonVariant.primary
                          : MuxButtonVariant.default_,
                      expanded: true,
                      onPressed: () => onAuthMethodChanged('password'),
                    ),
                  ),
                  const SizedBox(width: MuxSpacing.gapSm),
                  Expanded(
                    child: MuxButton(
                      label: l10n.connAuthPrivateKey,
                      variant: authMethod == 'key'
                          ? MuxButtonVariant.primary
                          : MuxButtonVariant.default_,
                      expanded: true,
                      onPressed: () => onAuthMethodChanged('key'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (authMethod == 'password')
                _buildPasswordInput(context)
              else
                _buildKeyDropdown(context, keysState),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordInput(BuildContext context) {
    final tokens = context.mux;
    final l10n = context.l10n;
    return ConnectionTextField(
      controller: passwordController,
      obscureText: obscurePassword,
      hintText: '••••••••••••',
      prefixIcon: Icon(Icons.key, color: tokens.t3, size: 20),
      suffixIcon: MuxIconButton(
        icon: obscurePassword ? Icons.visibility_off : Icons.visibility,
        tooltip: l10n.connAuthPassword,
        iconSize: 20,
        color: tokens.t3,
        onPressed: onObscurePasswordChanged,
      ),
      validator: (value) {
        if (!isEditing && (value == null || value.isEmpty)) {
          return l10n.connPasswordRequired;
        }
        return null;
      },
    );
  }

  InputDecoration _keyDecoration(BuildContext context, {Widget? prefixIcon}) {
    final tokens = context.mux;
    final radius = BorderRadius.circular(MuxRadii.rCtl);
    final border = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: tokens.l1),
    );
    return InputDecoration(
      filled: true,
      fillColor: tokens.bg1,
      isDense: true,
      constraints: const BoxConstraints(minHeight: MuxSizes.ctlH),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      prefixIcon: prefixIcon,
      prefixIconConstraints: prefixIcon == null
          ? null
          : const BoxConstraints(
              minWidth: MuxSizes.ctlH,
              minHeight: MuxSizes.ctlH,
            ),
      border: border,
      enabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: tokens.accentRing),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: tokens.badInk),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: tokens.badInk),
      ),
      errorStyle: tokens.textMeta.copyWith(color: tokens.badInk),
    );
  }

  Widget _buildKeyDropdown(BuildContext context, KeysState keysState) {
    final tokens = context.mux;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          initialValue: selectedKeyId,
          decoration: _keyDecoration(
            context,
            prefixIcon: Icon(
              Icons.vpn_key_outlined,
              color: tokens.t3,
              size: 20,
            ),
          ),
          dropdownColor: tokens.bg3,
          style: tokens.textSub.copyWith(color: tokens.t1),
          iconEnabledColor: tokens.t3,
          items: keysState.keys.map((key) {
            final damaged = !key.isAvailable;
            return DropdownMenuItem(
              value: key.id,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(key.name),
                  if (damaged) ...[
                    const SizedBox(width: 6),
                    Icon(Icons.warning_amber, size: 14, color: tokens.badInk),
                  ],
                ],
              ),
            );
          }).toList(),
          onChanged: (value) => onKeySelected(value),
          validator: (value) {
            if (authMethod == 'key' && value == null) {
              return l10n.connSelectKeyRequired;
            }
            return null;
          },
          hint: Text(
            keysState.keys.isEmpty
                ? l10n.connNoKeysAvailable
                : l10n.connSelectKey,
            style: tokens.textSub.copyWith(color: tokens.t3),
          ),
        ),
        if (authMethod == 'key' && keysState.keys.isEmpty) ...[
          const SizedBox(height: 8),
          Text(
            l10n.connNoKeysFoundAddInKeys,
            style: tokens.textMeta.copyWith(color: tokens.badInk),
          ),
        ],
        if (authMethod == 'key' &&
            selectedKeyId != null &&
            isKeyDamaged(keysState, selectedKeyId)) ...[
          const SizedBox(height: 8),
          _buildDamagedKeyWarning(context),
        ],
      ],
    );
  }

  Widget _buildDamagedKeyWarning(BuildContext context) {
    final tokens = context.mux;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: tokens.badTint,
        borderRadius: BorderRadius.circular(MuxRadii.rCtl),
        border: Border.all(color: tokens.badBorder),
      ),
      child: Text(
        context.l10n.connDamagedKeyWarning,
        style: tokens.textMeta.copyWith(color: tokens.badInk),
      ),
    );
  }
}
