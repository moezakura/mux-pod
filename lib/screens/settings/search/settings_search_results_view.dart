import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_button.dart';
import '../../../widgets/mux_row.dart';
import '../settings_category.dart';
import 'settings_search_item.dart';
import 'settings_search_provider.dart';
import '../widgets/settings_section_header.dart';

/// 検索結果ビュー。
///
/// クエリ非空のときに、カテゴリ一覧の代わりに表示する。
/// - カテゴリ別グループ: カテゴリ名見出しの下にヒットした項目を表示
/// - 空状態: settingsNoResults + settingsNoResultsHint + クリアボタン
/// - 結果タップ: スマホ = カテゴリ詳細へ push（クエリ保持）/
///   タブレット = カテゴリ選択 + クエリ clear
class SettingsSearchResultsView extends ConsumerWidget {
  /// 結果タイルのタップ時コールバック。
  ///
  /// スマホ: カテゴリ詳細画面への push / タブレット: カテゴリ選択 +
  /// クエリ clear。クエリ保持の有無もコールバック側で制御する。
  final void Function(BuildContext context, SettingsSearchItem item)
  onResultTap;

  const SettingsSearchResultsView({super.key, required this.onResultTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final tokens = context.mux;
    final hits = ref.watch(filteredSettingsProvider);
    if (hits.isEmpty) {
      return _EmptyResults(
        onClear: () => ref.read(settingsSearchProvider.notifier).clear(),
      );
    }

    final grouped = <SettingsCategory, List<SettingsSearchHit>>{};
    for (final hit in hits) {
      grouped.putIfAbsent(hit.item.category, () => []).add(hit);
    }

    final entries = grouped.entries.toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            MuxSpacing.pagePad,
            MuxSpacing.gapMd,
            MuxSpacing.pagePad,
            0,
          ),
          child: Text(l10n.settingsSearchResults, style: tokens.textMeta),
        ),
        for (var i = 0; i < entries.length; i++)
          SettingsGroup(
            title: entries[i].key.labelKey(l10n),
            showTopDivider: i > 0,
            children: [
              for (final hit in entries[i].value)
                MuxRow(
                  leading: hit.item.icon == null
                      ? null
                      : Icon(hit.item.icon, size: 20),
                  title: hit.item.title(l10n),
                  subtitle:
                      hit.item.groupLabel?.call(l10n) ??
                      entries[i].key.labelKey(l10n),
                  showChevron: true,
                  onTap: () => onResultTap(context, hit.item),
                ),
            ],
          ),
      ],
    );
  }
}

/// 空結果（クエリが存在するが一致なし）。
class _EmptyResults extends StatelessWidget {
  final VoidCallback onClear;

  const _EmptyResults({required this.onClear});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.mux;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MuxSpacing.pagePad,
        MuxSpacing.gapLg * 2,
        MuxSpacing.pagePad,
        MuxSpacing.gapLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.search_off, size: 40, color: tokens.t3),
          const SizedBox(height: MuxSpacing.touchGap),
          Text(
            l10n.settingsNoResults,
            textAlign: TextAlign.center,
            style: tokens.textTitle,
          ),
          const SizedBox(height: MuxSpacing.gapSm),
          Text(
            l10n.settingsNoResultsHint,
            textAlign: TextAlign.center,
            style: tokens.textMeta,
          ),
          const SizedBox(height: MuxSpacing.gapLg),
          Center(
            child: MuxButton(
              label: l10n.settingsClearSearch,
              icon: Icons.clear,
              variant: MuxButtonVariant.quiet,
              onPressed: onClear,
            ),
          ),
        ],
      ),
    );
  }
}
