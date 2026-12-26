import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/l10n_ext.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_text_field.dart';

/// 入力ダイアログのコンテンツ（Enter=改行、Ctrl/Cmd+Enter=送信）
class InputDialogContent extends StatefulWidget {
  // inventory: LEGACY-0088
  final String initialValue;
  final void Function(String value) onValueChanged;
  final Future<void> Function(String value) onSend;

  const InputDialogContent({
    super.key,
    this.initialValue = '',
    required this.onValueChanged,
    required this.onSend,
  });

  @override
  State<InputDialogContent> createState() => InputDialogContentState();
}

class InputDialogContentState extends State<InputDialogContent> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
    _focusNode = FocusNode();
    // キーイベントをハンドルするためにonKeyEventを設定
    _focusNode.onKeyEvent = _handleKeyEvent;
    // テキスト変更時に親へ通知
    _controller.addListener(_onTextChanged);
    // 自動フォーカス（カーソルを末尾に）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _focusNode.requestFocus();
      // カーソルを末尾に移動
      _controller.selection = TextSelection.collapsed(
        offset: _controller.text.length,
      );
    });
  }

  void _onTextChanged() {
    widget.onValueChanged(_controller.text);
  }

  /// Returns true when an IME composition range is open.
  bool get _isImeActive {
    final composing = _controller.value.composing;
    return composing.isValid && !composing.isCollapsed;
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _focusNode.onKeyEvent = null;
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  /// キーイベントをハンドル（Enter=改行、Ctrl/Cmd+Enter=送信）。
  ///
  /// HW キーボードでは Enter を改行として挿入し、Ctrl/Cmd+Enter でのみ送信する。
  /// IME 変換中（composing）は plain Enter を IME に譲り（ignored）、
  /// Ctrl/Cmd+Enter は消費のみ行う（送信・改行ともしない・制御文字混入防止）。
  /// 送信は KeyDown イベントのみで、リピート（長押し）による再送信は行わない。
  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    final isEnterKey =
        event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter;
    if ((event is KeyDownEvent || event is KeyRepeatEvent) && isEnterKey) {
      if (_isImeActive) {
        if (HardwareKeyboard.instance.isControlPressed ||
            HardwareKeyboard.instance.isMetaPressed) {
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      }
      if (HardwareKeyboard.instance.isControlPressed ||
          HardwareKeyboard.instance.isMetaPressed) {
        if (event is KeyDownEvent) {
          _handleSend();
        }
        return KeyEventResult.handled;
      }
      _insertNewline();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _insertNewline() {
    final text = _controller.text;
    final selection = _controller.selection;
    final start = selection.isValid
        ? selection.start.clamp(0, text.length).toInt()
        : text.length;
    final end = selection.isValid
        ? selection.end.clamp(start, text.length).toInt()
        : text.length;
    final newText = text.replaceRange(start, end, '\n');
    _controller.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: start + 1),
    );
  }

  Future<void> _handleSend() async {
    if (_isSending) return;
    FocusScope.of(context).unfocus();
    setState(() => _isSending = true);
    try {
      await widget.onSend(_controller.text);
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MuxTextField(
          controller: _controller,
          focusNode: _focusNode,
          hintText: context.l10n.termCommandHint,
          minLines: 1,
          maxLines: 6,
          keyboardType: TextInputType.multiline,
          textInputAction: TextInputAction.newline,
          contentPadding: const EdgeInsets.all(14),
        ),
        const SizedBox(height: MuxSpacing.touchGap),
        Row(
          children: [
            Expanded(
              child: MuxButton(
                label: context.l10n.termCancel,
                variant: MuxButtonVariant.quiet,
                expanded: true,
                onPressed: () => Navigator.pop(context),
              ),
            ),
            const SizedBox(width: MuxSpacing.touchGap),
            Expanded(
              flex: 2,
              child: MuxButton(
                label: context.l10n.termExecute,
                variant: MuxButtonVariant.primary,
                expanded: true,
                minHeight: 50,
                busy: _isSending,
                onPressed: _isSending ? null : _handleSend,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Factory that exposes [InputDialogContent] for widget tests.
///
/// Production code must never call this function.
@visibleForTesting
// inventory: TERM-SCREEN-004
Widget buildInputDialogContentForTesting({
  String initialValue = '',
  required void Function(String value) onValueChanged,
  required Future<void> Function(String value) onSend,
}) {
  return InputDialogContent(
    initialValue: initialValue,
    onValueChanged: onValueChanged,
    onSend: onSend,
  );
}
