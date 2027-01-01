import 'package:flutter/material.dart';

import '../../../theme/mux_tokens.dart';

class SettingsAppBarTitle extends StatelessWidget {
  final String text;

  const SettingsAppBarTitle({super.key, required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(text, style: context.mux.textTitle);
  }
}
