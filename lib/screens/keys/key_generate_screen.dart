import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/key_provider.dart';
import '../../services/keychain/ssh_key_service.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_badge.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_segmented_control.dart';
import '../../widgets/mux_text_field.dart';
import '../../widgets/mux_toast.dart';
import '../../widgets/mux_top_bar.dart';

/// SSH鍵生成画面
class KeyGenerateScreen extends ConsumerStatefulWidget {
  const KeyGenerateScreen({super.key});

  @override
  ConsumerState<KeyGenerateScreen> createState() => _KeyGenerateScreenState();
}

class _KeyGenerateScreenState extends ConsumerState<KeyGenerateScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  String _keyType = 'ed25519';
  int _rsaBits = 4096;
  bool _isGenerating = false;
  String? _statusMessage;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final l10n = context.l10n;

    return Scaffold(
      appBar: MuxTopBar(
        title: l10n.keyMgmtGenerateTitle,
        leading: const MuxTopBarBackButton(),
      ),
      body: Column(
        children: [
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  MuxSpacing.pagePad,
                  MuxSpacing.pagePad,
                  MuxSpacing.pagePad,
                  24,
                ),
                children: [
                  FormField<String>(
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: (_) {
                      if (_nameController.text.trim().isEmpty) {
                        return l10n.keyMgmtNameRequired;
                      }
                      return null;
                    },
                    builder: (field) {
                      return MuxTextField(
                        controller: _nameController,
                        label: l10n.keyMgmtKeyName,
                        hintText: l10n.keyMgmtKeyNameHint,
                        errorText: field.errorText,
                        onChanged: field.didChange,
                      );
                    },
                  ),
                  const SizedBox(height: 24),
                  Text(l10n.keyMgmtKeyType, style: tokens.textSection),
                  const SizedBox(height: 8),
                  MuxSegmentedControl(
                    segments: [
                      for (final type in const {
                        'ed25519': 'Ed25519',
                        'rsa': 'RSA',
                      }.entries)
                        MuxSegment(
                          label: type.value,
                          selected: _keyType == type.key,
                          onTap: () => setState(() => _keyType = type.key),
                        ),
                    ],
                  ),
                  if (_keyType == 'rsa') ...[
                    const SizedBox(height: 20),
                    Text(l10n.keyMgmtRsaKeySize, style: tokens.textSection),
                    const SizedBox(height: 8),
                    MuxSegmentedControl(
                      segments: [
                        for (final bits in const [2048, 3072, 4096])
                          MuxSegment(
                            label: l10n.keyMgmtBits(bits),
                            selected: _rsaBits == bits,
                            onTap: () => setState(() => _rsaBits = bits),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.keyMgmtRsaGenerationNote,
                      style: tokens.textMeta,
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
          ),
          _buildFoot(context),
        ],
      ),
    );
  }

  Widget _buildFoot(BuildContext context) {
    final tokens = context.mux;
    final l10n = context.l10n;
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.bg3,
        border: Border(top: BorderSide(color: tokens.l1)),
      ),
      child: SafeArea(
        top: false,
        bottom: !keyboardVisible,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            MuxSpacing.pagePad,
            12,
            MuxSpacing.pagePad,
            12,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_isGenerating && _statusMessage != null) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _statusMessage!,
                    textAlign: TextAlign.center,
                    style: tokens.textMeta,
                  ),
                ),
              ],
              MuxButton(
                label: l10n.keyMgmtGenerate,
                variant: MuxButtonVariant.primary,
                expanded: true,
                minHeight: 50,
                busy: _isGenerating,
                onPressed: _generate,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _generate() async {
    if (!_formKey.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();

    setState(() {
      _isGenerating = true;
      _statusMessage = context.l10n.keyMgmtGenerating;
    });

    try {
      final keyService = ref.read(sshKeyServiceProvider);
      final storage = ref.read(secureStorageProvider);
      final keysNotifier = ref.read(keysProvider.notifier);

      final keyId = const Uuid().v4();
      final name = _nameController.text.trim();

      // 鍵を生成
      SshKeyPair keyPair;
      if (_keyType == 'ed25519') {
        keyPair = await keyService.generateEd25519(comment: name);
      } else {
        // RSA生成は時間がかかる（UIをブロックするが許容範囲）
        setState(() {
          _statusMessage = context.l10n.keyMgmtGeneratingRsa;
        });
        // 一瞬UIを更新させるためにmicrotaskで実行
        await Future.delayed(const Duration(milliseconds: 50));
        keyPair = await keyService.generateRsa(bits: _rsaBits, comment: name);
      }

      setState(() {
        _statusMessage = context.l10n.keyMgmtSaving;
      });

      // 秘密鍵をSecureStorageに保存
      await storage.savePrivateKey(keyId, keyPair.privatePem);

      // メタデータをKeysNotifierに保存
      final meta = SshKeyMeta(
        id: keyId,
        name: name,
        type: keyPair.type,
        publicKey: keyPair.publicKeyString,
        fingerprint: keyPair.fingerprint,
        hasPassphrase: false,
        createdAt: DateTime.now(),
        comment: name,
        source: KeySource.generated,
      );
      await keysNotifier.add(meta);

      if (mounted) {
        Navigator.pop(context);
        showMuxToast(
          context,
          message: context.l10n.keyMgmtGeneratedSuccess(name),
          tone: MuxTone.ok,
        );
      }
    } catch (e) {
      if (mounted) {
        showMuxToast(
          context,
          message: context.l10n.keyMgmtGenerateFailed('$e'),
          tone: MuxTone.bad,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isGenerating = false;
          _statusMessage = null;
        });
      }
    }
  }
}
