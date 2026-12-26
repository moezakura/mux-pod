import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/key_provider.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_badge.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_text_field.dart';
import '../../widgets/mux_toast.dart';
import '../../widgets/mux_top_bar.dart';

/// SSH鍵インポート画面
class KeyImportScreen extends ConsumerStatefulWidget {
  const KeyImportScreen({super.key});

  @override
  ConsumerState<KeyImportScreen> createState() => _KeyImportScreenState();
}

class _KeyImportScreenState extends ConsumerState<KeyImportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _privateKeyController = TextEditingController();
  final _passphraseController = TextEditingController();
  final _pemFieldKey = GlobalKey<FormFieldState<String>>();
  bool _isImporting = false;
  String? _selectedFilePath;
  String? _pemValidationError;
  bool _isEncrypted = false;
  bool _showPassphrase = false;

  @override
  void dispose() {
    _nameController.dispose();
    _privateKeyController.dispose();
    _passphraseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final l10n = context.l10n;

    return Scaffold(
      appBar: MuxTopBar(
        title: l10n.keyMgmtImportTitle,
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
                  const SizedBox(height: 20),
                  MuxButton(
                    label: _selectedFilePath != null
                        ? _selectedFilePath!.split('/').last
                        : l10n.keyMgmtSelectFile,
                    icon: Icons.file_upload_outlined,
                    variant: MuxButtonVariant.default_,
                    expanded: true,
                    minHeight: 48,
                    onPressed: _pickFile,
                  ),
                  const SizedBox(height: 12),
                  Text(l10n.keyMgmtOrPaste, style: tokens.textMeta),
                  const SizedBox(height: 8),
                  FormField<String>(
                    key: _pemFieldKey,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    validator: (_) {
                      if (_privateKeyController.text.trim().isEmpty) {
                        return l10n.keyMgmtKeyRequired;
                      }
                      if (_pemValidationError != null) {
                        return _pemValidationError;
                      }
                      return null;
                    },
                    builder: (field) {
                      return MuxTextField(
                        controller: _privateKeyController,
                        label: l10n.keyMgmtPemLabel,
                        hintText: '-----BEGIN OPENSSH PRIVATE KEY-----',
                        errorText: _pemValidationError ?? field.errorText,
                        maxLines: 8,
                        onChanged: (value) {
                          if (_selectedFilePath != null) {
                            _selectedFilePath = null;
                          }
                          _onPemChanged(value);
                          field.didChange(value);
                        },
                      );
                    },
                  ),
                  if (_isEncrypted || _showPassphrase) ...[
                    const SizedBox(height: 16),
                    FormField<String>(
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      validator: (_) {
                        if (_isEncrypted &&
                            _passphraseController.text.isEmpty) {
                          return l10n.keyMgmtPassphraseRequiredError;
                        }
                        return null;
                      },
                      builder: (field) {
                        return MuxTextField(
                          controller: _passphraseController,
                          label: _isEncrypted
                              ? l10n.keyMgmtPassphraseRequired
                              : l10n.keyMgmtPassphraseOptional,
                          hintText: _isEncrypted
                              ? l10n.keyMgmtPassphraseDecryptHint
                              : l10n.keyMgmtPassphraseEmptyHint,
                          obscureText: true,
                          errorText: field.errorText,
                          onChanged: field.didChange,
                        );
                      },
                    ),
                  ],
                  if (!_isEncrypted && !_showPassphrase) ...[
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: MuxButton(
                        label: l10n.keyMgmtAddPassphrase,
                        variant: MuxButtonVariant.quiet,
                        expanded: true,
                        onPressed: () {
                          setState(() {
                            _showPassphrase = true;
                          });
                        },
                      ),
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
          child: MuxButton(
            label: context.l10n.keyMgmtImport,
            variant: MuxButtonVariant.primary,
            expanded: true,
            minHeight: 50,
            busy: _isImporting,
            onPressed: _import,
          ),
        ),
      ),
    );
  }

  void _onPemChanged(String value) {
    if (value.isEmpty) {
      setState(() {
        _pemValidationError = null;
        _isEncrypted = false;
      });
      return;
    }

    final keyService = ref.read(sshKeyServiceProvider);

    // PEM形式の基本的なバリデーション
    if (!value.contains('-----BEGIN') || !value.contains('-----END')) {
      setState(() {
        _pemValidationError = context.l10n.keyMgmtInvalidPem;
        _isEncrypted = false;
      });
      return;
    }

    try {
      // 暗号化されているかチェック
      final isEncrypted = keyService.isEncrypted(value);
      setState(() {
        _pemValidationError = null;
        _isEncrypted = isEncrypted;
        if (isEncrypted) {
          _showPassphrase = true;
        }
      });
    } catch (e) {
      setState(() {
        _pemValidationError = context.l10n.keyMgmtInvalidPem;
        _isEncrypted = false;
      });
    }
  }

  Future<void> _pickFile() async {
    try {
      final file = await FilePicker.pickFile(type: FileType.any);

      if (file != null) {
        // ファイル内容を読み取る
        String content;
        try {
          final bytes = await file.readAsBytes();
          content = String.fromCharCodes(bytes);
        } catch (_) {
          // 読み取りに失敗した
          if (mounted) {
            setState(() {
              _pemValidationError = context.l10n.keyMgmtCouldNotReadFile;
            });
          }
          return;
        }

        setState(() {
          _selectedFilePath = file.path ?? file.name;
          _privateKeyController.text = content;
        });

        // PEMの検証
        _onPemChanged(content);
        _pemFieldKey.currentState?.didChange(content);
      }
    } catch (e) {
      if (mounted) {
        showMuxToast(
          context,
          message: context.l10n.keyMgmtPickFileFailed('$e'),
          tone: MuxTone.bad,
        );
      }
    }
  }

  Future<void> _import() async {
    if (!_formKey.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();

    setState(() {
      _isImporting = true;
    });

    try {
      final keyService = ref.read(sshKeyServiceProvider);
      final storage = ref.read(secureStorageProvider);
      final keysNotifier = ref.read(keysProvider.notifier);

      final pemContent = _privateKeyController.text.trim();
      final passphrase = _passphraseController.text.isNotEmpty
          ? _passphraseController.text
          : null;
      final name = _nameController.text.trim();
      final keyId = const Uuid().v4();

      // PEMをパース
      final keyPair = await keyService.parseFromPem(
        pemContent,
        passphrase: passphrase,
        l10n: context.l10n,
      );

      // 秘密鍵をSecureStorageに保存
      await storage.savePrivateKey(keyId, pemContent);

      // パスフレーズがあれば保存
      if (passphrase != null) {
        await storage.savePassphrase(keyId, passphrase);
      }

      // メタデータをKeysNotifierに保存
      final meta = SshKeyMeta(
        id: keyId,
        name: name,
        type: keyPair.type,
        publicKey: keyPair.publicKeyString,
        fingerprint: keyPair.fingerprint,
        hasPassphrase: passphrase != null || _isEncrypted,
        createdAt: DateTime.now(),
        comment: name,
        source: KeySource.imported,
      );
      await keysNotifier.add(meta);

      if (mounted) {
        Navigator.pop(context);
        showMuxToast(
          context,
          message: context.l10n.keyMgmtImportedSuccess(name),
          tone: MuxTone.ok,
        );
      }
    } on FormatException catch (e) {
      // 無効なPEM形式またはパスフレーズエラー
      if (mounted) {
        final message = e.message.contains('passphrase')
            ? context.l10n.keyMgmtWrongPassphrase
            : context.l10n.keyMgmtInvalidKeyFormat(e.message);
        showMuxToast(context, message: message, tone: MuxTone.bad);
      }
    } catch (e) {
      if (mounted) {
        showMuxToast(
          context,
          message: context.l10n.keyMgmtImportFailed('$e'),
          tone: MuxTone.bad,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isImporting = false;
        });
      }
    }
  }
}
