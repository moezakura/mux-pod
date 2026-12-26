import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/key_provider.dart';
import '../../services/connection/proxy_config.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_sheet.dart';
import '../../widgets/mux_switch.dart';
import '../../widgets/mux_text_field.dart';
import '../../widgets/mux_segmented_control.dart';
import 'connection_form_components.dart';

/// hop 行の入力状態（view 用の参照・チェーン順）。
///
/// controller の所有者は親（[ConnectionFormScreen] の State）で、
/// このクラスは参照を運ぶだけのデータ。
class ProxyHopRowData {
  const ProxyHopRowData({
    required this.index,
    required this.hostController,
    required this.portController,
    required this.usernameController,
    required this.passwordController,
    required this.authMethod,
    required this.selectedKeyId,
  });

  /// チェーン順（0 始まり）。proxy_password キーの hopIndex と対応する。
  final int index;

  final TextEditingController hostController;
  final TextEditingController portController;
  final TextEditingController usernameController;

  /// パスワード入力（編集時の空欄 = 既存値維持）。
  final TextEditingController passwordController;

  /// 認証方式（`'password'` | `'key'`）。
  final String authMethod;

  /// 鍵認証時に選択された鍵 ID。
  final String? selectedKeyId;
}

/// ジャンプホストセクションの表示（🤝1: AuthSection 後・index 7+ 配置）。
///
/// 🤝2 multi-hop: hop 動的行（追加 / 削除・上限 [maxProxyHops]）・hop ごとの
/// Host / Port / Username / 認証方式 / credential 入力を担う。
/// 状態を持たない view。状態とコールバックは親から受領する。
/// 本セクションの全フィールドは [Key] ベースで参照する。
class ConnectionProxySection extends StatelessWidget {
  const ConnectionProxySection({
    super.key,
    required this.keysState,
    required this.isEditing,
    required this.enabled,
    required this.hopRows,
    required this.forwardHostController,
    required this.forwardPortController,
    required this.onEnabledChanged,
    required this.onHopAdded,
    required this.onHopRemoved,
    required this.onHopAuthChanged,
    required this.onHopKeySelected,
  });

  /// 鍵一覧状態（AuthSection と同一の [KeyNotifier] 由来）。
  final KeysState keysState;

  /// 編集モードかどうか（新規時は hop パスワード必須・AuthSection と同一規約）。
  final bool isEditing;

  /// ジャンプホスト経由スイッチの状態。
  final bool enabled;

  /// hop 行一覧（チェーン順）。
  final List<ProxyHopRowData> hopRows;

  final TextEditingController forwardHostController;
  final TextEditingController forwardPortController;

  /// スイッチの切替（選択値を親へ通知）。
  final ValueChanged<bool> onEnabledChanged;

  /// 「ホップを追加」のタップ。
  final VoidCallback onHopAdded;

  /// hop 行の削除タップ（[ProxyHopRowData.index] を親へ通知）。
  final ValueChanged<int> onHopRemoved;

  /// hop の認証方式変更（index と方式を親へ通知）。
  final void Function(int index, String method) onHopAuthChanged;

  /// hop の鍵選択（index と鍵 ID を親へ通知）。
  final void Function(int index, String? keyId) onHopKeySelected;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConnectionSectionHeader(title: context.l10n.connSectionProxy),
        Text(
          context.l10n.connProxyScopeHint,
          style: tokens.textMeta.copyWith(color: tokens.t3),
        ),
        const SizedBox(height: 8),
        _buildEnableSwitch(context),
        if (enabled) ...[
          const SizedBox(height: 12),
          for (var i = 0; i < hopRows.length; i++) ...[
            if (i > 0) ...[
              const SizedBox(height: 12),
              Container(height: 1, color: tokens.l1),
              const SizedBox(height: 12),
            ],
            _buildHopRow(context, hopRows[i]),
          ],
          const SizedBox(height: 14),
          Container(height: 1, color: tokens.l1),
          const SizedBox(height: 14),
          _buildForwardTarget(context),
          const SizedBox(height: 12),
          _buildAddHopButton(context),
        ],
      ],
    );
  }

  /// port 入力の正規化（空欄 = 22）を重複判定に使うための共通化。
  static int _normalizedPort(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return 22;
    return int.tryParse(text) ?? 0;
  }

  /// チェーン内 host:port 重複の検証（🤝2・connector validate と共用文言）。
  String? _validateHopDuplicate(
    BuildContext context,
    List<ProxyHopRowData> rows,
    int index,
    String? value,
  ) {
    final host = value?.trim() ?? '';
    if (host.isEmpty) {
      return context.l10n.connHostRequired;
    }
    final myPort = _normalizedPort(rows[index].portController.text);
    for (final other in rows) {
      if (other.index == index) continue;
      final otherHost = other.hostController.text.trim();
      if (otherHost.isEmpty) continue;
      if (otherHost == host &&
          _normalizedPort(other.portController.text) == myPort) {
        return context.l10n.connProxyDuplicateHop(host, myPort);
      }
    }
    return null;
  }

  Widget _buildEnableSwitch(BuildContext context) {
    final tokens = context.mux;
    return Row(
      children: [
        Expanded(
          child: Text(
            context.l10n.connProxyEnable,
            style: tokens.textSub.copyWith(color: tokens.t1),
          ),
        ),
        MuxSwitch(
          key: const Key('proxy_enable_switch'),
          value: enabled,
          onChanged: onEnabledChanged,
          semanticLabel: context.l10n.connProxyEnable,
        ),
      ],
    );
  }

  Widget _buildHopRow(BuildContext context, ProxyHopRowData row) {
    final tokens = context.mux;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.l10n.connProxyHopLabel(row.index + 1),
                style: tokens.textSub.copyWith(color: tokens.t2),
              ),
            ),
            if (hopRows.length > 1)
              MuxIconButton(
                key: Key('proxy_hop_remove_${row.index}'),
                icon: Icons.delete_outline,
                iconSize: 20,
                tooltip: context.l10n.connProxyRemoveHop,
                onPressed: () => onHopRemoved(row.index),
              ),
          ],
        ),
        const SizedBox(height: 8),
        ConnectionFieldLabel(label: context.l10n.connProxyHost),
        const SizedBox(height: 8),
        _buildHopHostInput(context, row),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 1,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ConnectionFieldLabel(label: context.l10n.connProxyPort),
                  const SizedBox(height: 8),
                  _buildHopPortInput(context, row),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ConnectionFieldLabel(label: context.l10n.connProxyUsername),
                  const SizedBox(height: 8),
                  _buildHopUsernameInput(context, row),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildHopAuthToggle(context, row),
        const SizedBox(height: 8),
        if (row.authMethod == 'key') ...[
          _buildHopKeySelector(context, row),
          if (keysState.keys.isEmpty) ...[
            const SizedBox(height: 8),
            Text(
              context.l10n.connNoKeysFoundAddInKeys,
              style: tokens.textMeta.copyWith(color: tokens.badInk),
            ),
          ],
        ] else
          _buildHopPasswordInput(context, row),
      ],
    );
  }

  Widget _buildHopHostInput(BuildContext context, ProxyHopRowData row) {
    return _ValidatedMuxField(
      fieldKey: Key('proxy_hop_host_${row.index}'),
      formKey: ValueKey('proxy_hop_host_${row.index}_form'),
      controller: row.hostController,
      semanticsLabel: context.l10n.connProxyHost,
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: TextInputType.url,
      hintText: 'bastion.example.com',
      validator: (value) =>
          _validateHopDuplicate(context, hopRows, row.index, value),
    );
  }

  Widget _buildHopPortInput(BuildContext context, ProxyHopRowData row) {
    return _ValidatedMuxField(
      fieldKey: Key('proxy_hop_port_${row.index}'),
      formKey: ValueKey('proxy_hop_port_${row.index}_form'),
      controller: row.portController,
      semanticsLabel: context.l10n.connProxyPort,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      hintText: '22',
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty) {
          return null;
        }
        final port = int.tryParse(text);
        if (port == null || port < 1 || port > 65535) {
          return context.l10n.connPortInvalid;
        }
        return null;
      },
    );
  }

  Widget _buildHopUsernameInput(BuildContext context, ProxyHopRowData row) {
    return _ValidatedMuxField(
      fieldKey: Key('proxy_hop_username_${row.index}'),
      formKey: ValueKey('proxy_hop_username_${row.index}_form'),
      controller: row.usernameController,
      semanticsLabel: context.l10n.connProxyUsername,
      autocorrect: false,
      enableSuggestions: false,
      hintText: 'root',
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return context.l10n.connUsernameRequired;
        }
        return null;
      },
    );
  }

  Widget _buildHopAuthToggle(BuildContext context, ProxyHopRowData row) {
    return MuxSegmentedControl(
      segments: [
        MuxSegment(
          key: Key('proxy_hop_auth_password_${row.index}'),
          label: context.l10n.connAuthPassword,
          selected: row.authMethod == 'password',
          onTap: () => onHopAuthChanged(row.index, 'password'),
        ),
        MuxSegment(
          key: Key('proxy_hop_auth_key_${row.index}'),
          label: context.l10n.connAuthPrivateKey,
          selected: row.authMethod == 'key',
          onTap: () => onHopAuthChanged(row.index, 'key'),
        ),
      ],
    );
  }

  Widget _buildHopPasswordInput(BuildContext context, ProxyHopRowData row) {
    final tokens = context.mux;
    return _ValidatedMuxField(
      fieldKey: Key('proxy_hop_password_${row.index}'),
      formKey: ValueKey('proxy_hop_password_${row.index}_form'),
      controller: row.passwordController,
      semanticsLabel: context.l10n.connAuthPassword,
      obscureText: true,
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: TextInputAction.done,
      hintText: '••••••••••••',
      prefixIcon: Icon(Icons.key, color: tokens.t3, size: 20),
      validator: (value) {
        // 編集時の空欄は既存パスワードを維持する。
        if (!isEditing && (value == null || value.isEmpty)) {
          return context.l10n.connPasswordRequired;
        }
        return null;
      },
    );
  }

  Widget _buildHopKeySelector(BuildContext context, ProxyHopRowData row) {
    return _HopKeyField(
      fieldKey: Key('proxy_hop_key_${row.index}'),
      formKey: ValueKey('proxy_hop_key_${row.index}_form'),
      keys: keysState.keys,
      selectedKeyId: row.selectedKeyId,
      onSelected: (keyId) => onHopKeySelected(row.index, keyId),
    );
  }

  Widget _buildForwardTarget(BuildContext context) {
    final tokens = context.mux;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ConnectionFieldLabel(label: context.l10n.connProxyForwardTarget),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: Semantics(
                label: context.l10n.connProxyHost,
                child: MuxTextField(
                  key: const Key('proxy_forward_host'),
                  controller: forwardHostController,
                  autocorrect: false,
                  enableSuggestions: false,
                  keyboardType: TextInputType.url,
                  hintText: '10.0.0.5',
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 1,
              child: _ValidatedMuxField(
                fieldKey: const Key('proxy_forward_port'),
                formKey: const ValueKey('proxy_forward_port_form'),
                controller: forwardPortController,
                semanticsLabel: context.l10n.connProxyPort,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                hintText: '22',
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) {
                    return null;
                  }
                  final port = int.tryParse(text);
                  if (port == null || port < 1 || port > 65535) {
                    return context.l10n.connPortInvalid;
                  }
                  return null;
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          context.l10n.connProxyForwardHint,
          style: tokens.textMeta.copyWith(color: tokens.t3),
        ),
      ],
    );
  }

  Widget _buildAddHopButton(BuildContext context) {
    final tokens = context.mux;
    final canAdd = hopRows.length < maxProxyHops;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MuxButton(
          key: const Key('proxy_add_hop'),
          label: context.l10n.connProxyAddHop,
          icon: Icons.add,
          onPressed: canAdd ? onHopAdded : null,
        ),
        if (!canAdd) ...[
          const SizedBox(height: 4),
          Text(
            context.l10n.connProxyMaxHops(maxProxyHops),
            style: tokens.textMeta.copyWith(color: tokens.t3),
          ),
        ],
      ],
    );
  }
}

class _ValidatedMuxField extends StatelessWidget {
  const _ValidatedMuxField({
    required this.fieldKey,
    required this.formKey,
    required this.controller,
    required this.validator,
    this.keyboardType,
    this.inputFormatters,
    this.obscureText = false,
    this.hintText,
    this.prefixIcon,
    this.semanticsLabel,
    this.autocorrect = true,
    this.enableSuggestions = true,
    this.textInputAction,
  });

  final Key fieldKey;
  final Key formKey;
  final TextEditingController controller;
  final FormFieldValidator<String> validator;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final bool obscureText;
  final String? hintText;
  final Widget? prefixIcon;
  final String? semanticsLabel;
  final bool autocorrect;
  final bool enableSuggestions;
  final TextInputAction? textInputAction;

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      key: formKey,
      initialValue: controller.text,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: validator,
      builder: (field) {
        final input = MuxTextField(
          key: fieldKey,
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          obscureText: obscureText,
          autocorrect: autocorrect,
          enableSuggestions: enableSuggestions,
          textInputAction: textInputAction,
          hintText: hintText,
          prefixIcon: prefixIcon,
          errorText: field.errorText,
          onChanged: field.didChange,
        );
        if (semanticsLabel == null) return input;
        return Semantics(label: semanticsLabel, child: input);
      },
    );
  }
}

class _HopKeyField extends StatefulWidget {
  const _HopKeyField({
    required this.fieldKey,
    required this.formKey,
    required this.keys,
    required this.selectedKeyId,
    required this.onSelected,
  });

  final Key fieldKey;
  final Key formKey;
  final List<SshKeyMeta> keys;
  final String? selectedKeyId;
  final ValueChanged<String> onSelected;

  @override
  State<_HopKeyField> createState() => _HopKeyFieldState();
}

class _HopKeyFieldState extends State<_HopKeyField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _nameFor(widget.selectedKeyId));
  }

  @override
  void didUpdateWidget(covariant _HopKeyField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedKeyId != widget.selectedKeyId ||
        oldWidget.keys != widget.keys) {
      _controller.text = _nameFor(widget.selectedKeyId);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _nameFor(String? keyId) {
    for (final key in widget.keys) {
      if (key.id == keyId) return key.name;
    }
    return '';
  }

  String? _availableSelectedId() {
    for (final key in widget.keys) {
      if (key.id == widget.selectedKeyId) return key.id;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    return FormField<String>(
      key: widget.formKey,
      initialValue: _availableSelectedId(),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator: (value) {
        if (value == null || value.isEmpty) {
          return context.l10n.connSelectKeyRequired;
        }
        return null;
      },
      builder: (field) => Semantics(
        label: context.l10n.connAuthPrivateKey,
        child: MuxTextField(
          key: widget.fieldKey,
          controller: _controller,
          readOnly: true,
          hintText: widget.keys.isEmpty
              ? context.l10n.connNoKeysAvailable
              : context.l10n.connSelectKey,
          prefixIcon: Icon(Icons.vpn_key_outlined, color: tokens.t3, size: 20),
          suffixIcon: widget.keys.isEmpty
              ? null
              : Icon(Icons.expand_more, color: tokens.t3, size: 20),
          errorText: field.errorText,
          onTap: widget.keys.isEmpty
              ? null
              : () async {
                  final chosen = await showMuxChoiceSheet<String>(
                    context,
                    title: context.l10n.connSelectKey,
                    selected: field.value,
                    cancelLabel: context.l10n.connCancel,
                    choices: [
                      for (final key in widget.keys)
                        MuxChoice(
                          value: key.id,
                          label: key.name,
                          icon: Icons.vpn_key_outlined,
                        ),
                    ],
                  );
                  if (chosen == null || !mounted) return;
                  _controller.text = _nameFor(chosen);
                  field.didChange(chosen);
                  widget.onSelected(chosen);
                },
        ),
      ),
    );
  }
}
