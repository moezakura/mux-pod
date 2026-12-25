import 'package:flutter/material.dart';

import '../services/custom_keys/custom_key_button.dart';
import 'custom_key_button_widget.dart';
import 'mux_key_row.dart';
import 'special_keys_bar_buttons.dart';
import 'special_keys_bar_tool_buttons.dart';
import 'special_keys_direct_input_engine.dart';
import 'special_keys_modifier_state.dart';

class SpecialKeysTokenView {
  SpecialKeysTokenView({
    required this.modifiers,
    required this.callbacks,
    required this.customButtons,
    required this.directInputEnabled,
    required this.sendSpecialKey,
    required this.sendLiteralKey,
    this.onInputTap,
    this.onDirectInputToggle,
    this.onImagePickRequested,
    this.onCustomButtonEdit,
    this.onHistory,
    this.onHideKeyboard,
    this.sendChord,
  });

  final SpecialKeysModifierState modifiers;
  final SpecialKeysBarCallbacks callbacks;
  final List<CustomKeyButton> customButtons;
  final bool directInputEnabled;
  final void Function(String tmuxKey) sendSpecialKey;
  final void Function(String key) sendLiteralKey;
  final VoidCallback? onInputTap;
  final VoidCallback? onDirectInputToggle;
  final VoidCallback? onImagePickRequested;
  final void Function(CustomKeyButton)? onCustomButtonEdit;
  final VoidCallback? onHistory;
  final VoidCallback? onHideKeyboard;
  final void Function(String tmuxKey)? sendChord;

  static const List<({String label, String tmuxKey})> ctrlChords = [
    (label: '^C stop', tmuxKey: 'C-c'),
    (label: '^D eof', tmuxKey: 'C-d'),
    (label: '^R search', tmuxKey: 'C-r'),
    (label: '^L clear', tmuxKey: 'C-l'),
    (label: '^Z suspend', tmuxKey: 'C-z'),
    (label: '^A start', tmuxKey: 'C-a'),
    (label: '^E end', tmuxKey: 'C-e'),
  ];

  static const String chordPrefix = 'chord:';
  static const Set<String> arrowTokens = {'left', 'up', 'down', 'right'};

  static List<String> visibleOf(
    List<String> tokens, {
    required bool directInputEnabled,
    required bool hasImage,
  }) => tokens
      .where(
        (t) => shouldRender(
          t,
          directInputEnabled: directInputEnabled,
          hasImage: hasImage,
        ),
      )
      .toList();

  static bool shouldRender(
    String token, {
    required bool directInputEnabled,
    required bool hasImage,
  }) {
    if (token == 'input') return !directInputEnabled;
    if (CustomKeyRows.directInputExtras.contains(token)) {
      return directInputEnabled;
    }
    if (token == 'image') return hasImage;
    return true;
  }

  Widget build(BuildContext context, String token, {double height = 40}) {
    if (token.startsWith(chordPrefix)) {
      return _buildChord(token, height: height);
    }
    switch (token) {
      case 'esc':
        return SpecialKeyButton(
          label: 'ESC',
          onTap: () => sendSpecialKey('Escape'),
          width: 48,
          height: height,
        );
      case 'tab':
        return SpecialKeyButton(
          label: 'TAB',
          onTap: () => sendSpecialKey('Tab'),
          width: 48,
          height: height,
        );
      case 'ctrl':
        return ModifierButton(
          label: 'CTRL',
          isPressed: modifiers.ctrl,
          isLocked: modifiers.ctrlLocked,
          onPressed: modifiers.toggleCtrl,
          width: 56,
          height: height,
        );
      case 'alt':
        return ModifierButton(
          label: 'ALT',
          isPressed: modifiers.alt,
          onPressed: modifiers.toggleAlt,
          width: 48,
          height: height,
        );
      case 'shift':
        return ModifierButton(
          label: 'SHIFT',
          isPressed: modifiers.shift,
          onPressed: modifiers.toggleShift,
          width: 56,
          height: height,
        );
      case 'enter':
        return EnterKeyButton(
          onTap: () => sendSpecialKey('Enter'),
          width: 56,
          height: height,
        );
      case 'senter':
        return ShiftEnterKeyButton(
          onTap: () => sendSpecialKey('S-Enter'),
          width: 64,
          height: height,
        );
      case 'slash':
        return LiteralKeyButton(
          label: '/',
          onTap: () => sendLiteralKey('/'),
          width: 44,
          height: height,
        );
      case 'dash':
        return LiteralKeyButton(
          label: '-',
          onTap: () => sendLiteralKey('-'),
          width: 44,
          height: height,
        );
      case 'bspace':
        return NavigationKeyButton(
          label: '\u232b',
          onTap: () => sendSpecialKey('BSpace'),
        );
      case 'pgup':
        return NavigationKeyButton(
          label: 'PgUp',
          onTap: () => sendSpecialKey('PPage'),
        );
      case 'pgdn':
        return NavigationKeyButton(
          label: 'PgDn',
          onTap: () => sendSpecialKey('NPage'),
        );
      case 'left':
        return ArrowKeyButton(
          icon: Icons.arrow_left,
          semanticLabel: 'Left',
          onTap: () => sendSpecialKey('Left'),
          onSwipeUp: () => sendSpecialKey('Home'),
        );
      case 'up':
        return ArrowKeyButton(
          icon: Icons.arrow_drop_up,
          semanticLabel: 'Up',
          onTap: () => sendSpecialKey('Up'),
          onSwipeUp: () => sendSpecialKey('PPage'),
          onHold: onHistory,
        );
      case 'down':
        return ArrowKeyButton(
          icon: Icons.arrow_drop_down,
          semanticLabel: 'Down',
          onTap: () => sendSpecialKey('Down'),
          onSwipeUp: () => sendSpecialKey('NPage'),
        );
      case 'right':
        return ArrowKeyButton(
          icon: Icons.arrow_right,
          semanticLabel: 'Right',
          onTap: () => sendSpecialKey('Right'),
          onSwipeUp: () => sendSpecialKey('End'),
        );
      case 'image':
        return SpecialKeysImageButton(onTap: onImagePickRequested);
      case 'di_toggle':
        return DirectInputToggleButton(
          isEnabled: directInputEnabled,
          onTap: onDirectInputToggle,
        );
      case 'input':
        return CmdInputButton(onTap: onInputTap);
      case 'hide_keyboard':
        return MuxKeyCap(
          label: 'Hide keyboard',
          minWidth: 44,
          maxWidth: 140,
          height: height,
          onTap: () => onHideKeyboard?.call(),
          semanticLabel: 'Hide keyboard',
        );
      case 'num1':
        return NumberKeyButton(label: '1', onTap: () => sendLiteralKey('1'));
      case 'num2':
        return NumberKeyButton(label: '2', onTap: () => sendLiteralKey('2'));
      case 'num3':
        return NumberKeyButton(label: '3', onTap: () => sendLiteralKey('3'));
      case 'num4':
        return NumberKeyButton(label: '4', onTap: () => sendLiteralKey('4'));
      default:
        final button = _buttonForToken(token);
        if (button == null) return const SizedBox.shrink();
        return _buildCustomKeyButton(button, height: height);
    }
  }

  Widget _buildChord(String token, {required double height}) {
    final index = int.tryParse(token.substring(chordPrefix.length));
    if (index == null || index < 0 || index >= ctrlChords.length) {
      return const SizedBox.shrink();
    }
    final chord = ctrlChords[index];
    return MuxKeyCap(
      label: chord.label,
      minWidth: 44,
      maxWidth: 82,
      height: height,
      onTap: () {
        final chordSender = sendChord;
        if (chordSender != null) {
          chordSender(chord.tmuxKey);
        } else {
          callbacks.onSpecialKeyPressed(chord.tmuxKey);
        }
      },
      semanticLabel: chord.label,
    );
  }

  CustomKeyButton? _buttonForToken(String token) {
    if (!CustomKeyRows.isCustomToken(token)) return null;
    final id = 'ck_${token.substring(3)}';
    for (final b in customButtons) {
      if (b.id == id) return b;
    }
    return null;
  }

  Widget _buildCustomKeyButton(CustomKeyButton button, {double height = 40}) {
    return CustomKeyButtonWidget(
      button: button,
      height: height,
      onKeyPressed: (key) {
        modifiers.clearAll();
        callbacks.onKeyPressed(key);
      },
      onSpecialKeyPressed: (key) {
        modifiers.clearAll();
        callbacks.onSpecialKeyPressed(key);
      },
      onEdit: (b) => onCustomButtonEdit?.call(b),
    );
  }
}
