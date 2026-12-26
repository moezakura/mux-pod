import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../navigation/current_tab_provider.dart';
import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_press.dart';
import '../../../widgets/mux_text_field.dart';
import '../search/settings_search_provider.dart';

/// 設定検索フィールド。
///
/// - autofocus: **無効**（画面表示時にキーボードを自動表示しない）
/// - クエリは [settingsSearchProvider] が正として controller と同期
///   （`ref.listen` で同期 — 検索結果タイルや空状態のクリアなど
///   Provider が更新される経路すべてを controller へ反映する）
/// - タブ離脱（currentTabProvider が Settings=4 以外へ）で unfocus し、
///   キーボードを自動で閉じる（L2-5 イベント表）
class SettingsSearchField extends ConsumerStatefulWidget {
  const SettingsSearchField({super.key});

  @override
  ConsumerState<SettingsSearchField> createState() =>
      _SettingsSearchFieldState();
}

class _SettingsSearchFieldState extends ConsumerState<SettingsSearchField> {
  late final TextEditingController _controller;
  final FocusNode _focusNode = FocusNode();

  /// HomeScreen のタブ順序: 0=Servers, 1=Keys, 2=Dashboard, 3=Notify, 4=Settings。
  /// home_screen.dart は担当外（読み取り専用）のため定数はこちらに持つ。
  static const int _settingsTabIndex = 4;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: ref.read(settingsSearchProvider));
    // suffix クリアボタン（controller.text 依存）をタイプ入力と同期する。
    _controller.addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerChanged);
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final l10n = context.l10n;

    // Provider が正: 外部（検索結果タイル・空状態のクリア等）からの変更を
    // controller へ反映。タイプ入力と同値の更新はスキップされるため、
    // 入力中のカーソル位置は動かない。
    ref.listen(settingsSearchProvider, (prev, query) {
      if (query != _controller.text) {
        _controller.text = query;
      }
    });

    // タブ離脱（Settings タブ以外へ切替）でフォーカスを外す。
    ref.listen(currentTabProvider, (prev, next) {
      if (prev == _settingsTabIndex && next != _settingsTabIndex) {
        _focusNode.unfocus();
      }
    });

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MuxSpacing.pagePad,
        MuxSpacing.gapMd,
        MuxSpacing.pagePad,
        MuxSpacing.gapMd,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: MuxSizes.ctlH),
        child: MuxTextField(
          controller: _controller,
          focusNode: _focusNode,
          autofocus: false,
          hintText: l10n.settingsSearchHint,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.search,
          autocorrect: false,
          enableSuggestions: false,
          contentPadding: const EdgeInsets.symmetric(
            vertical: MuxSpacing.touchGap,
          ),
          onChanged: (value) =>
              ref.read(settingsSearchProvider.notifier).setQuery(value),
          onSubmitted: (_) => _focusNode.unfocus(),
          prefixIcon: SizedBox(
            width: MuxSizes.ctlH,
            height: MuxSizes.ctlH,
            child: Center(
              child: Icon(Icons.search, size: 17, color: tokens.t3),
            ),
          ),
          suffixIcon: _controller.text.isNotEmpty
              ? Tooltip(
                  message: l10n.settingsClearSearch,
                  excludeFromSemantics: true,
                  child: MuxPress(
                    borderRadius: MuxRadii.rCtl,
                    semanticLabel: l10n.settingsClearSearch,
                    onTap: () {
                      _controller.clear();
                      ref.read(settingsSearchProvider.notifier).clear();
                    },
                    child: SizedBox(
                      width: MuxSizes.ctlH,
                      height: MuxSizes.ctlH,
                      child: Center(
                        child: Icon(Icons.clear, size: 17, color: tokens.t3),
                      ),
                    ),
                  ),
                )
              : null,
        ),
      ),
    );
  }
}
