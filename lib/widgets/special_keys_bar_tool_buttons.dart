import 'package:flutter/material.dart';

import 'mux_key_row.dart';

class ManageButton extends StatelessWidget {
  const ManageButton({
    super.key,
    required this.onTap,
    this.hapticFeedback = false,
  });

  final VoidCallback? onTap;
  final bool hapticFeedback;

  @override
  Widget build(BuildContext context) {
    return MuxKeyCap(
      icon: Icons.edit_outlined,
      onTap: () => onTap?.call(),
      semanticLabel: 'Manage buttons',
    );
  }
}

class NavigationKeyButton extends StatelessWidget {
  const NavigationKeyButton({
    super.key,
    required this.label,
    required this.onTap,
    this.hapticFeedback = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool hapticFeedback;

  @override
  Widget build(BuildContext context) {
    return MuxKeyCap(label: label, onTap: onTap);
  }
}

class ArrowKeyButton extends StatelessWidget {
  const ArrowKeyButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.hapticFeedback = false,
    this.semanticLabel,
    this.onSwipeUp,
    this.onHold,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool hapticFeedback;
  final String? semanticLabel;
  final VoidCallback? onSwipeUp;
  final VoidCallback? onHold;

  @override
  Widget build(BuildContext context) {
    return MuxKeyCap(
      icon: icon,
      onTap: onTap,
      onSwipeUp: onSwipeUp,
      onHold: onHold,
      semanticLabel: semanticLabel,
    );
  }
}

class SpecialKeysImageButton extends StatelessWidget {
  const SpecialKeysImageButton({
    super.key,
    required this.onTap,
    this.hapticFeedback = false,
  });

  final VoidCallback? onTap;
  final bool hapticFeedback;

  @override
  Widget build(BuildContext context) {
    return MuxKeyCap(
      icon: Icons.image_outlined,
      onTap: () => onTap?.call(),
      semanticLabel: 'Image',
    );
  }
}

class NumberKeyButton extends StatelessWidget {
  const NumberKeyButton({
    super.key,
    required this.label,
    required this.onTap,
    this.hapticFeedback = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool hapticFeedback;

  @override
  Widget build(BuildContext context) {
    return MuxKeyCap(label: label, onTap: onTap);
  }
}

class CmdInputButton extends StatelessWidget {
  const CmdInputButton({super.key, required this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return MuxKeyCap(
      icon: Icons.keyboard,
      label: 'Cmd',
      onTap: () => onTap?.call(),
      minWidth: 64,
      semanticLabel: 'Cmd',
    );
  }
}

class DirectInputToggleButton extends StatelessWidget {
  const DirectInputToggleButton({
    super.key,
    required this.isEnabled,
    required this.onTap,
    this.hapticFeedback = false,
  });

  final bool isEnabled;
  final VoidCallback? onTap;
  final bool hapticFeedback;

  @override
  Widget build(BuildContext context) {
    return MuxKeyCap(
      icon: isEnabled ? Icons.flash_on : Icons.flash_off,
      active: isEnabled,
      onTap: () => onTap?.call(),
      semanticLabel: isEnabled ? 'Direct input on' : 'Direct input off',
    );
  }
}
