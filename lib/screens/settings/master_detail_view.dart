import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n_ext.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_top_bar.dart';
import 'categories/settings_category_body.dart';
import 'search/settings_search_content_switcher.dart';
import 'widgets/settings_search_field.dart';
import 'search/settings_search_provider.dart';
import 'settings_category.dart';

class SettingsMasterDetailView extends ConsumerWidget {
  const SettingsMasterDetailView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(settingsCategoryProvider);
    final l10n = context.l10n;
    final tokens = context.mux;
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    final bottomInset =
        MediaQuery.paddingOf(context).bottom + MuxSpacing.gapLg * 2;
    return Scaffold(
      appBar: MuxTopBar(
        title: l10n.settingsTitle,
        leading: canPop
            ? MuxTopBarBackButton(label: l10n.settingsGroupTerminal)
            : null,
      ),
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 280,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: tokens.l1, width: 1),
                    ),
                  ),
                  child: const SettingsSearchField(),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.only(bottom: bottomInset),
                    child: SettingsSearchContentSwitcher(
                      selectedCategory: selected,
                      onResultTap: (context, item) {
                        FocusManager.instance.primaryFocus?.unfocus();
                        ref
                            .read(settingsSearchTargetProvider.notifier)
                            .show(SettingsSearchTarget(item.category, item.id));
                        ref
                            .read(settingsCategoryProvider.notifier)
                            .select(item.category);
                        ref.read(settingsSearchProvider.notifier).clear();
                      },
                      onCategorySelected: (category) {
                        FocusManager.instance.primaryFocus?.unfocus();
                        ref.read(settingsSearchTargetProvider.notifier).clear();
                        ref
                            .read(settingsCategoryProvider.notifier)
                            .select(category);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          VerticalDivider(width: 1, thickness: 1, color: context.mux.l1),
          Expanded(
            child: IndexedStack(
              index: selected.index,
              children: [
                for (final category in SettingsCategory.values)
                  SettingsCategoryBody(category: category),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
