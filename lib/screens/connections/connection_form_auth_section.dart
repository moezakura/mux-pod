import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/key_provider.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_segmented_control.dart';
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
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConnectionSectionHeader(title: l10n.connSectionAuth),
        MuxSegmentedControl(
          segments: [
            MuxSegment(
              label: l10n.connAuthPassword,
              selected: authMethod == 'password',
              onTap: () => onAuthMethodChanged('password'),
            ),
            MuxSegment(
              label: l10n.connAuthPrivateKey,
              selected: authMethod == 'key',
              onTap: () => onAuthMethodChanged('key'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (authMethod == 'password')
          _buildPasswordInput(context)
        else
          _buildKeyDropdown(context, keysState),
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
      semanticsLabel: l10n.connAuthPassword,
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: TextInputAction.done,
      prefixIcon: Icon(Icons.key, color: tokens.t3, size: 20),
      suffixIcon: MuxIconButton(
        icon: obscurePassword ? Icons.visibility_off : Icons.visibility,
        tooltip: obscurePassword
            ? l10n.connShowPassword
            : l10n.connHidePassword,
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
      errorMaxLines: 3,
    );
  }

  Widget _buildKeyDropdown(BuildContext context, KeysState keysState) {
    final tokens = context.mux;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: l10n.connAuthPrivateKey,
          child: DropdownButtonFormField<String>(
            initialValue: selectedKeyId,
            isExpanded: true,
            autovalidateMode: AutovalidateMode.onUserInteraction,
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
                    Flexible(
                      child: Text(
                        key.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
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
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tokens.textSub.copyWith(color: tokens.t3),
            ),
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
