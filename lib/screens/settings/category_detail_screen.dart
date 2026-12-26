import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../widgets/mux_top_bar.dart';
import 'categories/settings_category_body.dart';
import 'settings_category.dart';

class SettingsCategoryDetailScreen extends StatelessWidget {
  final SettingsCategory category;

  const SettingsCategoryDetailScreen({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: MuxTopBar(
        title: category.labelKey(l10n),
        leading: MuxTopBarBackButton(label: l10n.settingsTitle),
        // The first SettingsGroup in the body draws the group hairline.
        showBorder: false,
      ),
      body: SettingsCategoryBody(category: category, showTitle: false),
    );
  }
}
