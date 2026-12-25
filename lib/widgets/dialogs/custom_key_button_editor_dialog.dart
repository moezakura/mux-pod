import 'package:flutter/material.dart';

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
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _labelController = TextEditingController(text: widget.initialLabel);
    _steps = List.of(widget.initialSteps);
    _valueControllers = widget.initialSteps
        .map((s) => TextEditingController(text: s.value))
        .toList();
  }

  @override
  void dispose() {
    _labelController.dispose();
    for (final controller in _valueControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  static String _typeLabel(CustomKeyStepType type) {
    switch (type) {
      case CustomKeyStepType.text:
        return 'Text';
      case CustomKeyStepType.key:
        return 'Key';
      case CustomKeyStepType.pause:
        return 'Pause';
    }
  }

  static String _hintFor(CustomKeyStepType type) {
    switch (type) {
      case CustomKeyStepType.text:
        return 'Text to type';
      case CustomKeyStepType.key:
        return 'tmux key (Enter, C-c, …)';
      case CustomKeyStepType.pause:
        return 'Milliseconds';
    }
  }

  void _addStep() {
    setState(() {
      _steps.add(const CustomKeyStep(type: CustomKeyStepType.text, value: ''));
      _valueControllers.add(TextEditingController());
    });
  }

  void _deleteStep(int index) {
    setState(() {
      _steps.removeAt(index);
      _valueControllers.removeAt(index).dispose();
    });
  }

  void _moveStep(int index, int delta) {
    final target = index + delta;
    setState(() {
      final step = _steps.removeAt(index);
      _steps.insert(target, step);
      final controller = _valueControllers.removeAt(index);
      _valueControllers.insert(target, controller);
    });
  }

  void _changeType(int index, CustomKeyStepType? type) {
    if (type == null) return;
    setState(() {
      _steps[index] = CustomKeyStep(type: type, value: _steps[index].value);
    });
  }

  String? _validate() {
    if (_labelController.text.trim().isEmpty) return 'Label is required';
    if (_steps.isEmpty) return 'At least one step';
    for (var i = 0; i < _steps.length; i++) {
      final type = _steps[i].type;
      final value = _valueControllers[i].text;
      if ((type == CustomKeyStepType.text || type == CustomKeyStepType.key) &&
          value.trim().isEmpty) {
        return 'Step value is required';
      }
      if (type == CustomKeyStepType.pause &&
          !CustomKeyStep.isValid(type, value)) {
        return 'Invalid pause value';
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
    return MuxSheet(
      title: 'Button',
      cancelLabel: 'Cancel',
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
                  label: 'Delete',
                  variant: MuxButtonVariant.danger,
                  minHeight: 50,
                  onPressed: _confirmDelete,
                ),
              MuxButton(
                label: '+ Add step',
                variant: MuxButtonVariant.default_,
                minHeight: 50,
                onPressed: _addStep,
              ),
              MuxButton(
                label: 'Save',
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
            label: 'Label',
          ),
          const SizedBox(height: MuxSpacing.gapLg),
          Text('Steps', style: tokens.textSection),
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
    final confirm = await showMuxConfirm(
      context,
      title: 'Delete button?',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      destructive: true,
    );
    if (confirm && mounted) {
      navigator.pop();
      widget.onDelete?.call();
    }
  }

  Widget _buildStepRow(int index) {
    final tokens = context.mux;
    final isFirst = index == 0;
    final isLast = index == _steps.length - 1;
    return Column(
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
                          _typeLabel(type),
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
              tooltip: 'Move up',
              iconSize: 18,
              onPressed: isFirst ? null : () => _moveStep(index, -1),
            ),
            MuxIconButton(
              key: Key('step-down-$index'),
              icon: Icons.arrow_downward,
              tooltip: 'Move down',
              iconSize: 18,
              onPressed: isLast ? null : () => _moveStep(index, 1),
            ),
            MuxIconButton(
              key: Key('step-delete-$index'),
              icon: Icons.delete_outline,
              tooltip: 'Delete step',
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
          hintText: _hintFor(_steps[index].type),
        ),
      ],
    );
  }
}
