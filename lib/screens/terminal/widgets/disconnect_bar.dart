import 'package:flutter/material.dart';

import '../../../theme/mux_tokens.dart';

class DisconnectBar extends StatelessWidget {
  const DisconnectBar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(height: 2, color: context.mux.bad);
  }
}
