import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n_ext.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_top_bar.dart';
import 'category_detail_screen.dart';
import 'search/settings_search_content_switcher.dart';
import 'settings_category.dart';
import 'widgets/settings_search_field.dart';

class SettingsCategoryListView extends ConsumerWidget {
  const SettingsCategoryListView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    final headerExtent = math.max(
      _SearchFieldHeaderDelegate.minHeight,
      MediaQuery.textScalerOf(context).scale(20) + 24 + MuxSpacing.gapMd * 2,
    );
    final bottomInset = canPop
        ? MediaQuery.paddingOf(context).bottom + MuxSpacing.gapLg * 2
        : MuxSizes.bottomNav + MuxSizes.ctlH;
    return Scaffold(
      appBar: MuxTopBar(
        title: l10n.settingsTitle,
        leading: canPop
            ? MuxTopBarBackButton(label: l10n.settingsGroupTerminal)
            : null,
      ),
      body: CustomScrollView(
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: _SearchFieldHeaderDelegate(
              height: headerExtent,
              child: const SettingsSearchField(),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(0, 0, 0, bottomInset),
            sliver: SliverToBoxAdapter(
              child: SettingsSearchContentSwitcher(
                onResultTap: (context, item) {
                  FocusManager.instance.primaryFocus?.unfocus();
                  ref
                      .read(settingsSearchTargetProvider.notifier)
                      .show(SettingsSearchTarget(item.category, item.id));
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          SettingsCategoryDetailScreen(category: item.category),
                    ),
                  );
                },
                onCategorySelected: (category) {
                  FocusManager.instance.primaryFocus?.unfocus();
                  ref.read(settingsSearchTargetProvider.notifier).clear();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          SettingsCategoryDetailScreen(category: category),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// min/max must match so pinned header geometry stays valid.
class _SearchFieldHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Widget child;
  final double height;

  const _SearchFieldHeaderDelegate({required this.child, required this.height});

  static const double minHeight = 64;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final tokens = context.mux;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.bg2,
        border: Border(bottom: BorderSide(color: tokens.l1, width: 1)),
      ),
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _SearchFieldHeaderDelegate oldDelegate) =>
      child != oldDelegate.child || height != oldDelegate.height;
}
