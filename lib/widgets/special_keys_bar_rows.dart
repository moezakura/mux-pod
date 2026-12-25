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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Focus(
        onKeyEvent: engine.handleHardwareKeyEvent,
        child: Container(
          height: 40,
          decoration: BoxDecoration(
            color: tokens.fill2,
            borderRadius: BorderRadius.circular(MuxRadii.rCtl),
            border: Border.all(color: tokens.l2),
          ),
          child: Row(
            children: [
              Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  color: tokens.ok.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(MuxRadii.rChip),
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
                      'LIVE',
                      style: tokens.textCap.copyWith(color: tokens.okInk),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: engine.controller,
                  focusNode: engine.focusNode,
                  autofocus: true,
                  textInputAction: TextInputAction.send,
                  autocorrect: false,
                  smartDashesType: SmartDashesType.disabled,
                  smartQuotesType: SmartQuotesType.disabled,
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
                      vertical: 10,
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
