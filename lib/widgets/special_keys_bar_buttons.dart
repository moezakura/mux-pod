import 'package:flutter/material.dart';

import 'mux_key_row.dart';

double _capWidth(double? width) => width == null || width < 44 ? 44 : width;

class SpecialKeyButton extends StatelessWidget {
  const SpecialKeyButton({
    super.key,
    required this.label,
    required this.onTap,
    this.hapticFeedback = false,
    this.width,
    this.height = 40,
  });

  final String label;
  final VoidCallback onTap;
  final bool hapticFeedback;
  final double? width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return MuxKeyCap(
      label: label,
      onTap: onTap,
      minWidth: _capWidth(width),
      height: height,
    );
  }
}

class LiteralKeyButton extends StatelessWidget {
  const LiteralKeyButton({
    super.key,
    required this.label,
    required this.onTap,
    this.hapticFeedback = false,
    this.width,
    this.height = 40,
  });

  final String label;
  final VoidCallback onTap;
  final bool hapticFeedback;
  final double? width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return MuxKeyCap(
      label: label,
      onTap: onTap,
      minWidth: _capWidth(width),
      height: height,
    );
  }
}

class ModifierButton extends StatelessWidget {
  const ModifierButton({
    super.key,
    required this.label,
    required this.isPressed,
    required this.onPressed,
    this.hapticFeedback = false,
    this.width,
    this.isLocked = false,
    this.height = 40,
  });

  final String label;
  final bool isPressed;
  final VoidCallback onPressed;
  final bool hapticFeedback;
  final double? width;
  final bool isLocked;
  final double height;

  @override
  Widget build(BuildContext context) {
    return MuxKeyCap(
      label: label,
      active: isPressed,
      locked: isLocked,
      onTap: onPressed,
      minWidth: _capWidth(width),
      height: height,
    );
  }
}

class ShiftEnterKeyButton extends StatelessWidget {
  const ShiftEnterKeyButton({
    super.key,
    required this.onTap,
    this.hapticFeedback = false,
    this.width,
    this.height = 40,
  });

  final VoidCallback onTap;
  final bool hapticFeedback;
  final double? width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return MuxKeyCap(
      label: 'S-RET',
      onTap: onTap,
      minWidth: _capWidth(width),
      height: height,
    );
  }
}

class EnterKeyButton extends StatelessWidget {
  const EnterKeyButton({
    super.key,
    required this.onTap,
    this.hapticFeedback = false,
    this.width,
    this.height = 40,
  });

  final VoidCallback onTap;
  final bool hapticFeedback;
  final double? width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return MuxKeyCap(
      icon: Icons.keyboard_return,
      label: 'RET',
      onTap: onTap,
      minWidth: _capWidth(width),
      height: height,
      semanticLabel: 'RET',
    );
  }
}
