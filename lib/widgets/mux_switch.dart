import 'package:flutter/material.dart';

import '../theme/mux_tokens.dart';

const double _trackWidth = 51;
const double _trackHeight = 31;
const double _knobSize = 27;
const double _trackInset = (_trackHeight - _knobSize) / 2;
const double _knobTravel = _trackWidth - _knobSize - _trackInset * 2;

class MuxSwitch extends StatelessWidget {
  const MuxSwitch({
    super.key,
    required this.value,
    this.onChanged,
    this.semanticLabel,
    this.enabled = true,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final scheme = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final interactive = enabled && onChanged != null;
    final duration = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 160);

    final trackColor = !interactive && value
        ? tokens.t4
        : value
        ? tokens.accentFill
        : tokens.fill3;

    final track = AnimatedContainer(
      duration: duration,
      curve: MuxMotion.out,
      width: _trackWidth,
      height: _trackHeight,
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(_trackHeight / 2),
      ),
      foregroundDecoration: value
          ? null
          : BoxDecoration(
              borderRadius: BorderRadius.circular(_trackHeight / 2),
              border: Border.all(color: tokens.l1, width: 1),
            ),
      child: Stack(
        children: [
          AnimatedPositioned(
            duration: duration,
            curve: MuxMotion.out,
            left: value ? _trackInset + _knobTravel : _trackInset,
            top: _trackInset,
            width: _knobSize,
            height: _knobSize,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: scheme.onPrimary,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: scheme.shadow.withValues(alpha: 0.18),
                    blurRadius: 2,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );

    final content = SizedBox(
      width: _trackWidth,
      height: MuxSizes.ctlH,
      child: Center(
        child: interactive ? track : Opacity(opacity: 0.4, child: track),
      ),
    );

    void toggle() => onChanged?.call(!value);

    return Semantics(
      container: true,
      toggled: value,
      enabled: interactive,
      label: semanticLabel,
      onTap: interactive ? toggle : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: interactive ? toggle : null,
        child: content,
      ),
    );
  }
}
