import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../widgets/mux_top_bar.dart';
import 'category_detail_screen.dart';
import 'search/settings_search_content_switcher.dart';
import 'widgets/settings_search_field.dart';

class SettingsCategoryListView extends StatelessWidget {
  const SettingsCategoryListView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: MuxTopBar(title: l10n.settingsTitle),
      body: CustomScrollView(
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: _SearchFieldHeaderDelegate(
              child: const SettingsSearchField(),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(0, 0, 0, 100),
            sliver: SliverToBoxAdapter(
              child: SettingsSearchContentSwitcher(
                onResultTap: (context, item) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          SettingsCategoryDetailScreen(category: item.category),
                    ),
                  );
                },
                onCategorySelected: (category) {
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

  const _SearchFieldHeaderDelegate({required this.child});

  @override
  double get minExtent => _kSearchHeaderHeight;

  @override
  double get maxExtent => _kSearchHeaderHeight;

  static const double _kSearchHeaderHeight = 64;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _SearchFieldHeaderDelegate oldDelegate) =>
      child != oldDelegate.child;
}
