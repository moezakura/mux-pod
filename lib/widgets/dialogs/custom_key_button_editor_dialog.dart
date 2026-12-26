import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../services/custom_keys/custom_key_button.dart';
import '../../theme/mux_tokens.dart';
import '../mux_button.dart';
import '../mux_sheet.dart';
import '../mux_text_field.dart';

/// Pops `(label.trim(), steps)` on Save and `null` on Cancel.
class CustomKeyButtonEditorDialog extends StatefulWidget {
  const CustomKeyButtonEditorDialog({
    super.key,
    required this.initialLabel,
    required this.initialSteps,
    this.onDelete,
  });

  final String initialLabel;
  final List<CustomKeyStep> initialSteps;
  final VoidCallback? onDelete;

  @override
  State<CustomKeyButtonEditorDialog> createState() =>
      _CustomKeyButtonEditorDialogState();
}

class _CustomKeyButtonEditorDialogState
    extends State<CustomKeyButtonEditorDialog> {
  late final TextEditingController _labelController;
  late final List<CustomKeyStep> _steps;
  late final List<TextEditingController> _valueControllers;
  late final List<GlobalKey> _stepKeys;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _labelController = TextEditingController(text: widget.initialLabel);
    _steps = List.of(widget.initialSteps);
    _valueControllers = widget.initialSteps
        .map((s) => TextEditingController(text: s.value))
        .toList();
    _stepKeys = List.generate(widget.initialSteps.length, (_) => GlobalKey());
  }

  @override
  void dispose() {
    _labelController.dispose();
    for (final controller in _valueControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  static String _typeLabel(BuildContext context, CustomKeyStepType type) {
    final l10n = context.l10n;
    switch (type) {
      case CustomKeyStepType.text:
        return l10n.customKeysEditorStepTypeText;
      case CustomKeyStepType.key:
        return l10n.customKeysEditorStepTypeKey;
      case CustomKeyStepType.pause:
        return l10n.customKeysEditorStepTypePause;
    }
  }

  static String _hintFor(BuildContext context, CustomKeyStepType type) {
    final l10n = context.l10n;
    switch (type) {
      case CustomKeyStepType.text:
        return l10n.customKeysEditorStepHintText;
      case CustomKeyStepType.key:
        return l10n.customKeysEditorStepHintKey;
      case CustomKeyStepType.pause:
        return l10n.customKeysEditorStepHintPause;
    }
  }

  void _clearError() {
    if (_errorText == null) return;
    setState(() => _errorText = null);
  }

  void _revealStep(int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (index < 0 || index >= _stepKeys.length) return;
      final stepContext = _stepKeys[index].currentContext;
      if (stepContext == null) return;
      Scrollable.ensureVisible(
        stepContext,
        alignment: 1,
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 200),
        curve: MuxMotion.out,
      );
    });
  }

  void _addStep() {
    setState(() {
      _steps.add(const CustomKeyStep(type: CustomKeyStepType.text, value: ''));
      _valueControllers.add(TextEditingController());
      _stepKeys.add(GlobalKey());
      _errorText = null;
    });
    _revealStep(_steps.length - 1);
  }

  void _deleteStep(int index) {
    final controller = _valueControllers.removeAt(index);
    setState(() {
      _steps.removeAt(index);
      _stepKeys.removeAt(index);
      _errorText = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.dispose());
  }

  void _moveStep(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= _steps.length) return;
    setState(() {
      _steps.insert(target, _steps.removeAt(index));
      _valueControllers.insert(target, _valueControllers.removeAt(index));
      _stepKeys.insert(target, _stepKeys.removeAt(index));
      _errorText = null;
    });
    _revealStep(target);
  }

  void _changeType(int index, CustomKeyStepType? type) {
    if (type == null) return;
    setState(() {
      _steps[index] = CustomKeyStep(type: type, value: _steps[index].value);
      _errorText = null;
    });
  }

  String? _validate() {
    final l10n = context.l10n;
    if (_labelController.text.trim().isEmpty) {
      return l10n.customKeysEditorErrorLabelRequired;
    }
    if (_steps.isEmpty) return l10n.customKeysEditorErrorAtLeastOneStep;
    for (var i = 0; i < _steps.length; i++) {
      final type = _steps[i].type;
      final value = _valueControllers[i].text;
      if ((type == CustomKeyStepType.text || type == CustomKeyStepType.key) &&
          value.trim().isEmpty) {
        return l10n.customKeysEditorErrorStepValueRequired;
      }
      if (type == CustomKeyStepType.pause &&
          !CustomKeyStep.isValid(type, value)) {
        return l10n.customKeysEditorErrorInvalidPauseValue;
      }
    }
    return null;
  }

  void _save() {
    final error = _validate();
    if (error != null) {
      setState(() => _errorText = error);
      return;
    }
    final steps = <CustomKeyStep>[
      for (var i = 0; i < _steps.length; i++)
        CustomKeyStep(type: _steps[i].type, value: _valueControllers[i].text),
    ];
    Navigator.pop(context, (_labelController.text.trim(), steps));
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final l10n = context.l10n;
    return MuxSheet(
      title: l10n.customKeysEditorTitle,
      cancelLabel: l10n.commonCancel,
      onCancel: () => Navigator.pop(context),
      foot: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_errorText != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                _errorText!,
                style: tokens.textMeta.copyWith(color: tokens.badInk),
              ),
            ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (widget.onDelete != null)
                MuxButton(
                  key: const Key('dialog-delete'),
                  label: l10n.customKeysEditorDelete,
                  variant: MuxButtonVariant.danger,
                  minHeight: 50,
                  onPressed: _confirmDelete,
                ),
              MuxButton(
                label: l10n.customKeysEditorAddStep,
                variant: MuxButtonVariant.default_,
                minHeight: 50,
                onPressed: _addStep,
              ),
              MuxButton(
                label: l10n.commonSave,
                variant: MuxButtonVariant.primary,
                minHeight: 50,
                onPressed: _save,
              ),
            ],
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MuxTextField(
            key: const Key('label-field'),
            controller: _labelController,
            autofocus: true,
            label: l10n.customKeysEditorLabel,
            onChanged: (_) => _clearError(),
          ),
          const SizedBox(height: MuxSpacing.gapLg),
          Text(l10n.customKeysEditorSteps, style: tokens.textSection),
          const SizedBox(height: 8),
          for (var i = 0; i < _steps.length; i++) ...[
            if (i > 0) const SizedBox(height: MuxSpacing.touchGap),
            _buildStepRow(i),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final navigator = Navigator.of(context);
    final l10n = context.l10n;
    final confirm = await showMuxConfirm(
      context,
      title: l10n.customKeysEditorDeleteConfirmTitle,
      confirmLabel: l10n.customKeysEditorDelete,
      cancelLabel: l10n.commonCancel,
      destructive: true,
    );
    if (confirm && mounted) {
      navigator.pop();
      widget.onDelete?.call();
    }
  }

  Widget _buildStepRow(int index) {
    final tokens = context.mux;
    final l10n = context.l10n;
    final isFirst = index == 0;
    final isLast = index == _steps.length - 1;
    return KeyedSubtree(
      key: _stepKeys[index],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Container(
                  height: MuxSizes.ctlH,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    color: tokens.bg1,
                    borderRadius: BorderRadius.circular(MuxRadii.rCtl),
                    border: Border.all(color: tokens.l1),
                  ),
                  child: DropdownButton<CustomKeyStepType>(
                    key: Key('step-type-$index'),
                    value: _steps[index].type,
                    isDense: true,
                    isExpanded: true,
                    underline: const SizedBox.shrink(),
                    dropdownColor: tokens.bg6,
                    borderRadius: BorderRadius.circular(MuxRadii.rCtl),
                    iconEnabledColor: tokens.t3,
                    style: tokens.textSub.copyWith(color: tokens.t1),
                    items: [
                      for (final type in CustomKeyStepType.values)
                        DropdownMenuItem<CustomKeyStepType>(
                          value: type,
                          child: Text(
                            _typeLabel(context, type),
                            overflow: TextOverflow.ellipsis,
                            style: tokens.textSub.copyWith(color: tokens.t1),
                          ),
                        ),
                    ],
                    onChanged: (value) => _changeType(index, value),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              MuxIconButton(
                key: Key('step-up-$index'),
                icon: Icons.arrow_upward,
                tooltip: l10n.customKeysEditorStepMoveUp,
                iconSize: 18,
                onPressed: isFirst ? null : () => _moveStep(index, -1),
              ),
              MuxIconButton(
                key: Key('step-down-$index'),
                icon: Icons.arrow_downward,
                tooltip: l10n.customKeysEditorStepMoveDown,
                iconSize: 18,
                onPressed: isLast ? null : () => _moveStep(index, 1),
              ),
              MuxIconButton(
                key: Key('step-delete-$index'),
                icon: Icons.delete_outline,
                tooltip: l10n.customKeysEditorStepDelete,
                iconSize: 18,
                color: tokens.bad,
                onPressed: () => _deleteStep(index),
              ),
            ],
          ),
          const SizedBox(height: MuxSpacing.gapSm),
          MuxTextField(
            key: Key('step-value-$index'),
            controller: _valueControllers[index],
            hintText: _hintFor(context, _steps[index].type),
            onChanged: (_) => _clearError(),
          ),
        ],
      ),
    );
  }
}
