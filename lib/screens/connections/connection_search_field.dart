import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_text_field.dart';

/// 検索テキストフィールド（IME・controller 所有）。
class SearchField extends StatefulWidget {
  final String initialValue;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const SearchField({
    super.key,
    required this.initialValue,
    required this.onChanged,
    required this.onClear,
  });

  @override
  State<SearchField> createState() => SearchFieldState();
}

class SearchFieldState extends State<SearchField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void didUpdateWidget(covariant SearchField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialValue != oldWidget.initialValue &&
        widget.initialValue != _controller.text) {
      _controller.value = TextEditingValue(
        text: widget.initialValue,
        selection: TextSelection.collapsed(offset: widget.initialValue.length),
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    return Semantics(
      label: context.l10n.connSearchHint,
      child: MuxTextField(
        controller: _controller,
        autofocus: true,
        hintText: context.l10n.connSearchHint,
        keyboardType: TextInputType.text,
        textInputAction: TextInputAction.search,
        autocorrect: false,
        enableSuggestions: false,
        prefixIcon: Icon(Icons.search, size: 17, color: tokens.t3),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        onChanged: (value) {
          setState(() {});
          widget.onChanged(value);
        },
        suffixIcon: _controller.text.isNotEmpty
            ? MuxIconButton(
                icon: Icons.clear,
                tooltip: context.l10n.connClearSearch,
                iconSize: 16,
                color: tokens.t3,
                onPressed: () {
                  _controller.clear();
                  setState(() {});
                  widget.onClear();
                },
              )
            : null,
      ),
    );
  }
}
