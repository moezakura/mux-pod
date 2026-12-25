import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../theme/mux_tokens.dart';
import '../sections/about_section.dart';
import '../sections/behavior_section.dart';
import '../sections/connection_section.dart';
import '../sections/display_section.dart';
import '../settings_category.dart';
import '../widgets/settings_section_header.dart';

/// カテゴリの内容（タブレット右ペイン IndexedStack 子 / スマホ詳細 push 中身 共用）。
///
/// スマホではカテゴリ名を上部バーに表示するため、本文では省略する。
class SettingsCategoryBody extends ConsumerWidget {
  final SettingsCategory category;

  final bool showTitle;

  const SettingsCategoryBody({
    super.key,
    required this.category,
    this.showTitle = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    final bottomInset = canPop
        ? MediaQuery.paddingOf(context).bottom + MuxSpacing.gapLg * 2
        : MuxSizes.bottomNav + MuxSizes.ctlH;
    return ListView(
      key: const Key('settingsScrollArea'),
      padding: EdgeInsets.only(bottom: bottomInset),
      children: [
        if (showTitle) SettingsSectionHeader(title: category.labelKey(l10n)),
        switch (category) {
          SettingsCategory.display => const DisplaySection(),
          SettingsCategory.behavior => const BehaviorSection(),
          SettingsCategory.connection => const ConnectionSection(),
          SettingsCategory.about => const AboutSection(),
        },
      ],
    );
  }
}
