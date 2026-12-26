import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/custom_keys_provider.dart';
import '../../services/custom_keys/custom_key_button.dart';
import '../../theme/app_theme.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/dialogs/custom_key_button_editor_dialog.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_press.dart';
import '../../widgets/mux_row.dart';
import '../../widgets/mux_sheet.dart';
import '../../widgets/mux_top_bar.dart';

/// Full editor for custom key buttons: the button library plus the row
/// layout strips for the special keys bar.
class CustomKeysScreen extends ConsumerWidget {
  const CustomKeysScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(customKeysProvider);
    final tokens = context.mux;
    final l10n = context.l10n;
    final canPop = ModalRoute.of(context)?.canPop ?? false;

    return Scaffold(
      appBar: MuxTopBar(
        title: context.l10n.settingsCustomButtons,
        leading: canPop ? const MuxTopBarBackButton() : null,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                MuxSection(
                  title: l10n.customKeysSectionButtons,
                  children: [
                    MuxRow(
                      leading: const Icon(Icons.add),
                      title: context.l10n.customKeysAddButton,
                      onTap: () => _addButton(context, ref),
                    ),
                    for (final button in state.buttons)
                      MuxRow(
                        leading: const Icon(Icons.keyboard_outlined),
                        title: button.label,
                        subtitle: _stepSummary(context, button.steps),
                        trailing: MuxIconButton(
                          key: Key('delete-${button.id}'),
                          icon: Icons.delete_outline,
                          tooltip: l10n.customKeysDeleteButtonTooltip,
                          color: tokens.bad,
                          onPressed: () => ref
                              .read(customKeysProvider.notifier)
                              .deleteButton(button.id),
                        ),
                        onTap: () => _editButton(context, ref, button),
                      ),
                  ],
                ),
                for (var row = 0; row < state.rows.length; row++) ...[
                  _RowHeader(
                    title: l10n.customKeysRowTitle(row + 1),
                    onAdd: () =>
                        _addButton(context, ref, row: row, toIndex: null),
                    onDelete: () =>
                        ref.read(customKeysProvider.notifier).removeRow(row),
                    addKey: Key('row-$row-add'),
                    deleteKey: Key('row-$row-delete'),
                  ),
                  _buildRowStrip(context, ref, state, row, state.rows[row]),
                ],
                MuxSection(
                  showDivider: false,
                  children: [
                    MuxRow(
                      key: const Key('add-row'),
                      leading: const Icon(Icons.playlist_add),
                      title: context.l10n.customKeysAddRow,
                      enabled: state.rows.length < CustomKeyRows.maxRows,
                      onTap: state.rows.length >= CustomKeyRows.maxRows
                          ? null
                          : () =>
                                ref.read(customKeysProvider.notifier).addRow(),
                    ),
                  ],
                ),
                MuxSection(
                  title: l10n.customKeysUnused,
                  showDivider: false,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                      child: Text(
                        l10n.customKeysShelfHint,
                        style: tokens.textMeta,
                      ),
                    ),
                    _buildShelfStrip(context, ref, state, state.unusedTokens()),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// A horizontal strip of draggable chips with drop slots interleaved so a
  /// chip can be dropped at any index (the trailing slot appends). The whole
  /// strip is also a drop target that appends, so a sloppy drop is not lost.
  Widget _buildRowStrip(
    BuildContext context,
    WidgetRef ref,
    CustomKeysState state,
    int row,
    List<String> tokens,
  ) {
    final children = <Widget>[];
    for (var i = 0; i <= tokens.length; i++) {
      if (i > 0) {
        final token = tokens[i - 1];
        final button = CustomKeyRows.isCustomToken(token)
            ? _buttonForToken(state, token)
            : null;
        if (!CustomKeyRows.isCustomToken(token) || button != null) {
          children.add(
            _draggableChip(
              context,
              ref,
              key: Key('chip-$row-$token'),
              token: token,
              button: button,
              state: state,
              row: row,
              index: i - 1,
            ),
          );
        }
      }
      children.add(_dropSlot(context, ref, row, i));
    }

    return DragTarget<String>(
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) => ref
          .read(customKeysProvider.notifier)
          .placeToken(details.data, toRow: row, toIndex: tokens.length),
      builder: (context, candidates, rejected) {
        final active = candidates.isNotEmpty;
        final mux = context.mux;
        return Container(
          key: Key('layout-row-$row'),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(MuxRadii.rCard),
            color: active ? mux.accentTint : mux.bg1,
            border: Border.all(color: active ? mux.accentBorder : mux.l1),
          ),
          // Wrap, never a horizontal scroller: during a drag the strip cannot
          // be scrolled, so every chip and drop slot has to stay on screen.
          child: Wrap(
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ...children,
              // An empty row renders nothing in the bar; say so, otherwise the
              // row looks broken rather than unused.
              if (tokens.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    context.l10n.customKeysRowEmpty,
                    style: mux.textMeta,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  /// The "Unused" shelf: a single drop target covering the whole strip. Any
  /// chip dropped here is removed from every row and hidden from the bar.
  Widget _buildShelfStrip(
    BuildContext context,
    WidgetRef ref,
    CustomKeysState state,
    List<String> tokens,
  ) {
    final chips = <Widget>[];
    for (final token in tokens) {
      final button = CustomKeyRows.isCustomToken(token)
          ? _buttonForToken(state, token)
          : null;
      if (CustomKeyRows.isCustomToken(token) && button == null) continue;
      chips.add(
        _draggableChip(
          context,
          ref,
          key: Key('chip-shelf-$token'),
          token: token,
          button: button,
          state: state,
        ),
      );
    }

    return DragTarget<String>(
      key: const Key('slot-shelf'),
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) => ref
          .read(customKeysProvider.notifier)
          .placeToken(details.data, toRow: CustomKeyRows.shelfRow, toIndex: 0),
      builder: (context, candidates, rejected) {
        final active = candidates.isNotEmpty;
        final mux = context.mux;
        return Container(
          key: const Key('layout-shelf'),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          constraints: const BoxConstraints(minHeight: 56),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(MuxRadii.rCard),
            color: active ? mux.accentTint : mux.bg1,
            border: Border.all(color: active ? mux.accentBorder : mux.l1),
          ),
          child: chips.isEmpty
              ? Center(
                  child: Text(
                    context.l10n.customKeysShelfEmpty,
                    style: mux.textMeta,
                  ),
                )
              : Wrap(spacing: 8, runSpacing: 8, children: chips),
        );
      },
    );
  }

  /// A chip that starts a drag on long-press. A plain tap still reaches the
  /// chip underneath, so custom chips keep their editor-open tap behaviour.
  Widget _draggableChip(
    BuildContext context,
    WidgetRef ref, {
    required Key key,
    required String token,
    required CustomKeyButton? button,
    required CustomKeysState state,
    int? row,
    int? index,
  }) {
    Widget visual({required bool elevated}) {
      final chip = button == null
          ? _standardChip(context, token)
          : _customChip(context, ref, button);
      if (!elevated) return chip;
      return Material(
        type: MaterialType.transparency,
        elevation: 4,
        borderRadius: BorderRadius.circular(MuxRadii.rChip),
        clipBehavior: Clip.antiAlias,
        child: chip,
      );
    }

    final actions = row == null || index == null
        ? _shelfChipActions(context, ref, state, token)
        : _rowChipActions(context, ref, state, row, index, token);
    final draggable = LongPressDraggable<String>(
      key: key,
      data: token,
      feedback: visual(elevated: true),
      childWhenDragging: Opacity(opacity: 0.4, child: visual(elevated: false)),
      child: visual(elevated: false),
    );
    if (actions.isEmpty) return draggable;
    return MergeSemantics(
      child: Semantics(customSemanticsActions: actions, child: draggable),
    );
  }

  Map<CustomSemanticsAction, VoidCallback> _rowChipActions(
    BuildContext context,
    WidgetRef ref,
    CustomKeysState state,
    int row,
    int index,
    String token,
  ) {
    final l10n = context.l10n;
    final notifier = ref.read(customKeysProvider.notifier);
    final rowTokens = state.rows[row];
    final actions = <CustomSemanticsAction, VoidCallback>{};
    if (index > 0) {
      actions[CustomSemanticsAction(label: l10n.customKeysMoveLeft)] = () =>
          notifier.placeToken(token, toRow: row, toIndex: index - 1);
    }
    if (index < rowTokens.length - 1) {
      // placeToken interprets toIndex against the pre-move row, so +1 skips
      // this chip and +2 lands after the next one.
      actions[CustomSemanticsAction(label: l10n.customKeysMoveRight)] = () =>
          notifier.placeToken(token, toRow: row, toIndex: index + 2);
    }
    if (row > 0) {
      final targetIndex = index > state.rows[row - 1].length
          ? state.rows[row - 1].length
          : index;
      actions[CustomSemanticsAction(label: l10n.customKeysMoveUp)] = () =>
          notifier.placeToken(token, toRow: row - 1, toIndex: targetIndex);
    }
    if (row < state.rows.length - 1) {
      final targetIndex = index > state.rows[row + 1].length
          ? state.rows[row + 1].length
          : index;
      actions[CustomSemanticsAction(label: l10n.customKeysMoveDown)] = () =>
          notifier.placeToken(token, toRow: row + 1, toIndex: targetIndex);
    }
    actions[CustomSemanticsAction(label: l10n.customKeysMoveToUnused)] = () =>
        notifier.placeToken(token, toRow: CustomKeyRows.shelfRow, toIndex: 0);
    return actions;
  }

  Map<CustomSemanticsAction, VoidCallback> _shelfChipActions(
    BuildContext context,
    WidgetRef ref,
    CustomKeysState state,
    String token,
  ) {
    final l10n = context.l10n;
    final notifier = ref.read(customKeysProvider.notifier);
    final actions = <CustomSemanticsAction, VoidCallback>{};
    if (state.rows.isEmpty) {
      actions[CustomSemanticsAction(label: l10n.customKeysMoveToRow(1))] = () {
        notifier.addRow();
        notifier.placeToken(token, toRow: 0, toIndex: 0);
      };
      return actions;
    }
    for (var row = 0; row < state.rows.length; row++) {
      final targetIndex = state.rows[row].length;
      actions[CustomSemanticsAction(
        label: l10n.customKeysMoveToRow(row + 1),
      )] = () =>
          notifier.placeToken(token, toRow: row, toIndex: targetIndex);
    }
    return actions;
  }

  Widget _standardChip(BuildContext context, String token) {
    final tokens = context.mux;
    final mono = AppTheme.monoTextStyle.fontFamily;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: tokens.fill2,
        borderRadius: BorderRadius.circular(MuxRadii.rCtl),
        border: Border.all(color: tokens.l2),
      ),
      child: Text(
        CustomKeyRows.tokenLabel(token) ?? token,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: tokens.textMeta.copyWith(
          color: tokens.t2,
          fontFamily: mono,
          fontFeatures: const [ui.FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  Widget _customChip(
    BuildContext context,
    WidgetRef ref,
    CustomKeyButton button,
  ) {
    final tokens = context.mux;
    final mono = AppTheme.monoTextStyle.fontFamily;
    return MuxPress(
      borderRadius: MuxRadii.rCtl,
      semanticLabel: button.label,
      onTap: () => _editButton(context, ref, button),
      child: Container(
        constraints: const BoxConstraints(
          minWidth: MuxSizes.ctlH,
          minHeight: MuxSizes.ctlH,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: tokens.fill2,
          borderRadius: BorderRadius.circular(MuxRadii.rCtl),
          border: Border.all(color: tokens.l2),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.tune, size: 14, color: tokens.accentInk),
            const SizedBox(width: MuxSpacing.gapSm),
            Flexible(
              child: Text(
                button.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tokens.textMeta.copyWith(
                  color: tokens.t1,
                  fontFamily: mono,
                  fontFeatures: const [ui.FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dropSlot(BuildContext context, WidgetRef ref, int row, int index) {
    return DragTarget<String>(
      key: Key('slot-$row-$index'),
      onWillAcceptWithDetails: (_) => true,
      onAcceptWithDetails: (details) => ref
          .read(customKeysProvider.notifier)
          .placeToken(details.data, toRow: row, toIndex: index),
      builder: (context, candidates, rejected) {
        final active = candidates.isNotEmpty;
        final tokens = context.mux;
        return Container(
          width: 12,
          height: MuxSizes.ctlH,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(MuxRadii.rChip),
            color: active ? tokens.accentTintStrong : null,
            border: active ? Border.all(color: tokens.accentBorder) : null,
          ),
        );
      },
    );
  }

  /// Creates a button and places it in [row].
  ///
  /// [toIndex] null appends, 0 prepends. When [row] is out of range (the layout
  /// has no rows yet) a row is created first, so the button is never invisible.
  Future<void> _addButton(
    BuildContext context,
    WidgetRef ref, {
    int row = 0,
    int? toIndex = 0,
  }) async {
    final result = await _openEditor(
      context,
      initialLabel: '',
      initialSteps: const [
        CustomKeyStep(type: CustomKeyStepType.text, value: ''),
      ],
    );
    if (result == null) return;
    final notifier = ref.read(customKeysProvider.notifier);
    if (ref.read(customKeysProvider).rows.isEmpty) notifier.addRow();
    final target = row < ref.read(customKeysProvider).rows.length ? row : 0;
    final button = notifier.addButton(result.$1, result.$2);
    notifier.placeToken(
      'ck:${button.id.substring(3)}',
      toRow: target,
      toIndex: toIndex ?? ref.read(customKeysProvider).rows[target].length,
    );
  }

  Future<void> _editButton(
    BuildContext context,
    WidgetRef ref,
    CustomKeyButton button,
  ) async {
    final result = await _openEditor(
      context,
      initialLabel: button.label,
      initialSteps: button.steps,
      onDelete: () =>
          ref.read(customKeysProvider.notifier).deleteButton(button.id),
    );
    if (result == null) return;
    ref
        .read(customKeysProvider.notifier)
        .updateButton(button.id, label: result.$1, steps: result.$2);
  }

  Future<(String, List<CustomKeyStep>)?> _openEditor(
    BuildContext context, {
    required String initialLabel,
    required List<CustomKeyStep> initialSteps,
    VoidCallback? onDelete,
  }) {
    return showMuxSheet<(String, List<CustomKeyStep>)>(
      context,
      builder: (_, _) => CustomKeyButtonEditorDialog(
        initialLabel: initialLabel,
        initialSteps: initialSteps,
        onDelete: onDelete,
      ),
    );
  }

  static CustomKeyButton? _buttonForToken(CustomKeysState state, String token) {
    return state.buttonById('ck_${token.substring(3)}');
  }

  static String _stepSummary(BuildContext context, List<CustomKeyStep> steps) {
    final l10n = context.l10n;
    return steps
        .map(
          (s) => switch (s.type) {
            CustomKeyStepType.text => "'${s.value}'",
            CustomKeyStepType.key => s.value,
            CustomKeyStepType.pause => l10n.customKeysSummaryPause(s.value),
          },
        )
        .join(' + ');
  }
}

/// Section header for one layout row: the label plus a delete affordance.
class _RowHeader extends StatelessWidget {
  const _RowHeader({
    required this.title,
    required this.onAdd,
    required this.onDelete,
    required this.addKey,
    required this.deleteKey,
  });

  final String title;
  final VoidCallback onAdd;
  final VoidCallback onDelete;
  final Key addKey;
  final Key deleteKey;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(left: 16, right: 4, top: 10),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tokens.textSection,
              ),
            ),
          ),
          MuxIconButton(
            key: addKey,
            icon: Icons.add,
            tooltip: l10n.customKeysNewButtonTooltip,
            onPressed: onAdd,
          ),
          MuxIconButton(
            key: deleteKey,
            icon: Icons.delete_outline,
            tooltip: l10n.customKeysDeleteRowTooltip,
            color: tokens.bad,
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}
