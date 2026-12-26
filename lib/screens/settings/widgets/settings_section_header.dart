import 'package:flutter/material.dart';

import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_row.dart';

class SettingsSectionHeader extends StatelessWidget {
  final String title;

  const SettingsSectionHeader({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 22, 16, 8),
      child: Semantics(
        header: true,
        child: Text(title, style: context.mux.textSection),
      ),
    );
  }
}

class SettingsGroup extends StatelessWidget {
  const SettingsGroup({
    super.key,
    this.title,
    required this.children,
    this.showTopDivider = true,
    this.flatTopPadding = 8,
    this.showDivider = true,
    this.dividerIndent = 62,
  });

  final String? title;
  final List<Widget> children;
  final bool showTopDivider;
  final double flatTopPadding;
  final bool showDivider;
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showTopDivider) Container(height: 1, color: tokens.l1),
        if (title != null)
          SettingsSectionHeader(title: title!)
        else if (flatTopPadding > 0)
          SizedBox(height: flatTopPadding),
        MuxSection(
          showDivider: showDivider,
          dividerIndent: dividerIndent,
          children: children,
        ),
      ],
    );
  }
}
