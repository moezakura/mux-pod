import 'package:flutter/material.dart';

import '../l10n/l10n_ext.dart';
import '../theme/mux_tokens.dart';
import 'special_keys_direct_input_engine.dart';
import 'special_keys_token_view.dart';

class RowLayout {
  const RowLayout({required this.visibleRows, required this.pencilHost});

  final List<List<String>> visibleRows;
  final int pencilHost;
}

class SpecialKeysBarLayout {
  SpecialKeysBarLayout._();

  static RowLayout compute(
    List<List<String>> rows, {
    required bool directInputEnabled,
    required bool hasImage,
  }) {
    final visibleRows = [
      for (final row in rows)
        SpecialKeysTokenView.visibleOf(
          row,
          directInputEnabled: directInputEnabled,
          hasImage: hasImage,
        ),
    ];
    final pencilHost = visibleRows.indexWhere((row) => row.isNotEmpty);
    return RowLayout(visibleRows: visibleRows, pencilHost: pencilHost);
  }
}

class DirectInputRow extends StatelessWidget {
  const DirectInputRow({super.key, required this.engine});

  final SpecialKeysDirectInputEngine engine;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Focus(
        onKeyEvent: engine.handleHardwareKeyEvent,
        child: Container(
          constraints: const BoxConstraints(minHeight: 40),
          decoration: BoxDecoration(
            color: tokens.bg1,
            borderRadius: BorderRadius.circular(MuxRadii.rCtl),
            border: Border.all(color: tokens.l1),
          ),
          child: Row(
            children: [
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: tokens.okTint,
                  borderRadius: BorderRadius.circular(MuxRadii.rChip),
                  border: Border.all(color: tokens.okBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: tokens.ok,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Live',
                      style: tokens.textCap.copyWith(
                        fontWeight: FontWeight.w500,
                        color: tokens.okInk,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: TextField(
                  controller: engine.controller,
                  focusNode: engine.focusNode,
                  autofocus: true,
                  textInputAction: TextInputAction.send,
                  autocorrect: false,
                  smartDashesType: SmartDashesType.disabled,
                  smartQuotesType: SmartQuotesType.disabled,
                  maxLines: 1,
                  textAlignVertical: TextAlignVertical.center,
                  onSubmitted: engine.handleSubmitted,
                  style: tokens.textBody.copyWith(
                    fontSize: 14,
                    height: 20 / 14,
                    color: tokens.t1,
                  ),
                  decoration: InputDecoration(
                    hintText: context.l10n.keyBarTypeHere,
                    hintStyle: tokens.textBody.copyWith(
                      fontSize: 14,
                      height: 20 / 14,
                      color: tokens.t4,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
