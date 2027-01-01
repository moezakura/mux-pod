import 'package:flutter/material.dart';

import '../services/custom_keys/custom_key_button.dart';
import 'mux_key_row.dart';

class CustomKeyButtonWidget extends StatefulWidget {
  const CustomKeyButtonWidget({
    super.key,
    required this.button,
    required this.onKeyPressed,
    required this.onSpecialKeyPressed,
    required this.onEdit,
    this.hapticFeedback = false,
    this.height = 40,
  });

  final CustomKeyButton button;
  final void Function(String) onKeyPressed;
  final void Function(String) onSpecialKeyPressed;
  final void Function(CustomKeyButton) onEdit;
  final bool hapticFeedback;
  final double height;

  @override
  State<CustomKeyButtonWidget> createState() => _CustomKeyButtonWidgetState();
}

class _CustomKeyButtonWidgetState extends State<CustomKeyButtonWidget> {
  bool _executing = false;

  Future<void> _execute() async {
    if (_executing) return;
    _executing = true;
    try {
      for (final step in widget.button.steps) {
        switch (step.type) {
          case CustomKeyStepType.text:
            widget.onKeyPressed(step.value);
          case CustomKeyStepType.key:
            widget.onSpecialKeyPressed(step.value);
          case CustomKeyStepType.pause:
            final ms = int.tryParse(step.value.trim());
            if (ms != null && ms > 0) {
              await Future<void>.delayed(Duration(milliseconds: ms));
              if (!mounted) return;
            }
        }
      }
    } finally {
      _executing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MuxKeyCap(
      label: widget.button.label,
      onTap: _execute,
      onLongPress: () => widget.onEdit(widget.button),
      height: widget.height,
      maxWidth: 96,
      accent: true,
      semanticLabel: widget.button.label,
    );
  }
}
