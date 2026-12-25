import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n_ext.dart';
import '../../navigation/current_tab_provider.dart';
import '../../providers/key_provider.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_badge.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_row.dart';
import '../../widgets/mux_sheet.dart';
import '../../widgets/mux_switch.dart';
import '../../widgets/mux_toast.dart';
import '../../widgets/mux_top_bar.dart';
import 'key_generate_screen.dart';
import 'key_import_screen.dart';
import 'widgets/key_tile.dart';

/// SSH鍵一覧画面
class KeysScreen extends ConsumerStatefulWidget {
  const KeysScreen({super.key});

  @override
  ConsumerState<KeysScreen> createState() => _KeysScreenState();
}

class _KeysScreenState extends ConsumerState<KeysScreen> {
  /// 破損鍵モーダルを表示済みか（同一セッション内で一度だけ表示する）
  bool _damagedKeysDialogShown = false;

  @override
  Widget build(BuildContext context) {
    final keysState = ref.watch(keysProvider);

    // 破損鍵が検出された場合、起動時に一度だけモーダルを表示する
    ref.listen(keysProvider, (prev, next) {
      if (!_damagedKeysDialogShown && next.damagedKeys.isNotEmpty) {
        _damagedKeysDialogShown = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showDamagedKeysDialog(next.damagedKeys);
        });
      }
    });

    return Scaffold(
      appBar: _buildAppBar(context, ref, keysState),
      body: _buildBody(context, ref, keysState),
    );
  }

  MuxTopBar _buildAppBar(BuildContext context, WidgetRef ref, KeysState state) {
    final l10n = context.l10n;
    return MuxTopBar(
      title: l10n.keyMgmtTitle,
      countBadge: state.keys.isEmpty ? null : '${state.keys.length}',
      actions: [
        MuxIconButton(
          icon: Icons.settings,
          tooltip: l10n.keyMgmtSettings,
          onPressed: () => ref.read(currentTabProvider.notifier).setTab(4),
        ),
        if (state.keys.isNotEmpty)
          MuxIconButton(
            icon: Icons.add,
            tooltip: l10n.keyMgmtAddKey,
            onPressed: () => _showAddKeyOptions(context),
          ),
      ],
    );
  }

  Widget _buildBody(BuildContext context, WidgetRef ref, KeysState state) {
    final tokens = context.mux;
    final l10n = context.l10n;

    // ローディング中
    if (state.isLoading) {
      return Center(child: CircularProgressIndicator(color: tokens.accent));
    }

    // エラー
    if (state.error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(MuxSpacing.pagePad),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 40, color: tokens.bad),
              const SizedBox(height: MuxSpacing.gapLg),
              Text(
                l10n.keyMgmtLoadError('${state.error}'),
                textAlign: TextAlign.center,
                style: tokens.textMeta,
              ),
              const SizedBox(height: MuxSpacing.gapLg),
              MuxButton(
                label: l10n.keyMgmtRetry,
                onPressed: () => ref.read(keysProvider.notifier).reload(),
              ),
            ],
          ),
        ),
      );
    }

    // 空状態
    if (state.keys.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(MuxSpacing.pagePad),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.vpn_key_outlined, size: 48, color: tokens.t4),
              const SizedBox(height: MuxSpacing.gapLg),
              Text(
                l10n.keyMgmtEmpty,
                textAlign: TextAlign.center,
                style: tokens.textTitle,
              ),
              const SizedBox(height: MuxSpacing.gapSm),
              Text(
                l10n.keyMgmtEmptyHint,
                textAlign: TextAlign.center,
                style: tokens.textMeta,
              ),
              const SizedBox(height: MuxSpacing.gapLg),
              MuxButton(
                label: l10n.keyMgmtAddKey,
                icon: Icons.add,
                variant: MuxButtonVariant.primary,
                onPressed: () => _showAddKeyOptions(context),
              ),
            ],
          ),
        ),
      );
    }

    // 鍵一覧
    return ListView(
      padding: const EdgeInsets.only(top: 4, bottom: 32),
      children: [
        MuxSection(
          children: [
            for (final keyMeta in state.keys)
              KeyTile(
                key: ValueKey(keyMeta.id),
                keyMeta: keyMeta,
                onCopyPublicKey: () {
                  _copyPublicKey(context, keyMeta);
                },
                onDelete: () {
                  _showDeleteConfirmation(context, ref, keyMeta);
                },
              ),
          ],
        ),
      ],
    );
  }

  void _copyPublicKey(BuildContext context, SshKeyMeta keyMeta) {
    if (keyMeta.publicKey != null) {
      Clipboard.setData(ClipboardData(text: keyMeta.publicKey!));
      showMuxToast(
        context,
        message: context.l10n.keyMgmtPublicKeyCopied,
        tone: MuxTone.ok,
      );
    }
  }

  Future<void> _showDeleteConfirmation(
    BuildContext context,
    WidgetRef ref,
    SshKeyMeta keyMeta,
  ) async {
    final confirmed = await showMuxConfirm(
      context,
      title: context.l10n.keyMgmtDeleteKeyTitle,
      message: context.l10n.keyMgmtDeleteKeyMessage(keyMeta.name),
      confirmLabel: context.l10n.keyMgmtDelete,
      cancelLabel: context.l10n.keyMgmtCancel,
      destructive: true,
      icon: Icons.delete_outline,
    );
    if (!confirmed || !context.mounted) return;
    await _deleteKey(context, ref, keyMeta);
  }

  Future<void> _deleteKey(
    BuildContext context,
    WidgetRef ref,
    SshKeyMeta keyMeta,
  ) async {
    try {
      final storage = ref.read(secureStorageProvider);
      final keysNotifier = ref.read(keysProvider.notifier);

      // SecureStorageから秘密鍵を削除
      await storage.deletePrivateKey(keyMeta.id);

      // パスフレーズがあれば削除
      if (keyMeta.hasPassphrase) {
        await storage.deletePassphrase(keyMeta.id);
      }

      // メタデータを削除
      await keysNotifier.remove(keyMeta.id);

      if (context.mounted) {
        showMuxToast(
          context,
          message: context.l10n.keyMgmtDeleted(keyMeta.name),
          tone: MuxTone.ok,
        );
      }
    } catch (e) {
      if (context.mounted) {
        showMuxToast(
          context,
          message: context.l10n.keyMgmtDeleteFailed('$e'),
          tone: MuxTone.bad,
        );
      }
    }
  }

  void _showAddKeyOptions(BuildContext context) {
    showMuxSheet<void>(
      context,
      builder: (sheetContext, controller) {
        final l10n = sheetContext.l10n;
        return MuxSheet(
          title: l10n.keyMgmtAddKey,
          padding: EdgeInsets.zero,
          child: SafeArea(
            top: false,
            child: MuxSection(
              children: [
                MuxRow(
                  leading: const Icon(Icons.add_circle_outline),
                  title: l10n.keyMgmtGenerateNew,
                  subtitle: l10n.keyMgmtGenerateNewSubtitle,
                  onTap: () {
                    controller.close();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const KeyGenerateScreen(),
                      ),
                    );
                  },
                ),
                MuxRow(
                  leading: const Icon(Icons.file_upload_outlined),
                  title: l10n.keyMgmtImportKey,
                  subtitle: l10n.keyMgmtImportKeySubtitle,
                  onTap: () {
                    controller.close();
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const KeyImportScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 破損鍵検出モーダル（削除 or 保持を選択）
  Future<void> _showDamagedKeysDialog(List<SshKeyMeta> damagedKeys) async {
    if (!mounted) return;
    final l10n = context.l10n;
    final selected = <String>{};

    await showMuxSheet<void>(
      context,
      builder: (sheetContext, controller) {
        final tokens = sheetContext.mux;
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return MuxSheet(
              title: l10n.keyMgmtDamagedKeysTitle,
              scrollable: true,
              foot: Row(
                children: [
                  Expanded(
                    child: MuxButton(
                      label: l10n.keyMgmtKeepDamaged,
                      variant: MuxButtonVariant.quiet,
                      onPressed: () => controller.close(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: MuxButton(
                      label: l10n.keyMgmtDeleteSelected,
                      variant: MuxButtonVariant.danger,
                      minHeight: 50,
                      onPressed: selected.isEmpty
                          ? null
                          : () async {
                              await _deleteDamagedKeys(selected.toList());
                              if (!controller.isClosed) {
                                controller.close();
                              }
                            },
                    ),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.keyMgmtDamagedKeysMessage,
                    style: tokens.textSub.copyWith(color: tokens.t2),
                  ),
                  const SizedBox(height: MuxSpacing.gapMd),
                  MuxSection(
                    children: [
                      for (final key in damagedKeys)
                        MuxRow(
                          title: key.name,
                          subtitle:
                              '${key.type} · ${_shortFingerprint(key.fingerprint)}',
                          selected: selected.contains(key.id),
                          trailing: MuxSwitch(
                            value: selected.contains(key.id),
                            semanticLabel: key.name,
                            onChanged: (checked) {
                              setSheetState(() {
                                if (checked) {
                                  selected.add(key.id);
                                } else {
                                  selected.remove(key.id);
                                }
                              });
                            },
                          ),
                          onTap: () {
                            setSheetState(() {
                              if (selected.contains(key.id)) {
                                selected.remove(key.id);
                              } else {
                                selected.add(key.id);
                              }
                            });
                          },
                        ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// 選択された破損鍵（メタデータ + 秘密鍵）を削除する
  Future<void> _deleteDamagedKeys(List<String> keyIds) async {
    final storage = ref.read(secureStorageProvider);
    final keysNotifier = ref.read(keysProvider.notifier);
    try {
      for (final id in keyIds) {
        await storage.deletePrivateKey(id);
        await storage.deletePassphrase(id);
        await keysNotifier.remove(id);
      }
    } catch (e) {
      if (mounted) {
        showMuxToast(
          context,
          message: context.l10n.keyMgmtDeleteFailed('$e'),
          tone: MuxTone.bad,
        );
      }
    }
  }

  /// フィンガープリントの先頭を短縮表示する
  String _shortFingerprint(String? fingerprint) {
    if (fingerprint == null) return '';
    return fingerprint.length > 12 ? fingerprint.substring(0, 12) : fingerprint;
  }
}
