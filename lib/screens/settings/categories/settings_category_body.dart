import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../theme/mux_tokens.dart';
import '../sections/about_section.dart';
import '../settings_row_keys.dart';
import '../sections/behavior_section.dart';
import '../sections/connection_section.dart';
import '../sections/display_section.dart';
import '../settings_category.dart';
import '../widgets/settings_section_header.dart';

/// カテゴリの内容（タブレット右ペイン IndexedStack 子 / スマホ詳細 push 中身 共用）。
///
/// スマホではカテゴリ名を上部バーに表示するため、本文では省略する。
class SettingsCategoryBody extends ConsumerStatefulWidget {
  final SettingsCategory category;

  final bool showTitle;

  const SettingsCategoryBody({
    super.key,
    required this.category,
    this.showTitle = true,
  });

  @override
  ConsumerState<SettingsCategoryBody> createState() =>
      _SettingsCategoryBodyState();
}

class _SettingsCategoryBodyState extends ConsumerState<SettingsCategoryBody> {
  static BuildContext? _contextForKey(BuildContext root, Key key) {
    if (root is! Element) return null;
    if (root.widget.key == key) return root;
    BuildContext? result;
    root.visitChildren((child) {
      result ??= _contextForKey(child, key);
    });
    return result;
  }

  void _reveal(SettingsSearchTarget target) {
    if (!mounted) return;
    if (ref.read(settingsSearchTargetProvider) != target) return;
    ref.read(settingsSearchTargetProvider.notifier).clear();
    final targetContext =
        _contextForKey(context, settingsRowKey(target.id)) ??
        _contextForKey(context, settingsRowKey(settingsRevealRowId(target.id)));
    if (targetContext == null) return;
    Scrollable.ensureVisible(
      targetContext,
      alignment: 0.28,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : MuxMotion.pagePush,
      curve: MuxMotion.out,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    final bottomInset = canPop
        ? MediaQuery.paddingOf(context).bottom + MuxSpacing.gapLg * 2
        : MuxSizes.bottomNav + MuxSizes.ctlH;
    final target = ref.watch(settingsSearchTargetProvider);
    if (target != null && target.category == widget.category) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _reveal(target));
    }
    return SingleChildScrollView(
      key: const Key('settingsScrollArea'),
      padding: EdgeInsets.only(bottom: bottomInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.showTitle)
            SettingsSectionHeader(title: widget.category.labelKey(l10n)),
          switch (widget.category) {
            SettingsCategory.display => const DisplaySection(),
            SettingsCategory.behavior => const BehaviorSection(),
            SettingsCategory.connection => const ConnectionSection(),
            SettingsCategory.about => const AboutSection(),
          },
        ],
      ),
    );
  }
}
