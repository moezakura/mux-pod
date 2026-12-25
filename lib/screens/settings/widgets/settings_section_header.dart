import 'package:flutter/material.dart';

import '../../../theme/mux_tokens.dart';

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
