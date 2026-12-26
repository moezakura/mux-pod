import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/mux_tokens.dart';

double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

final Expando<Color> _placeholderInkCache = Expando<Color>('placeholderInk');

Color _placeholderInk(MuxTokens tokens) => _placeholderInkCache[tokens] ??=
    _contrastRatio(tokens.t3, tokens.bg1) >= 4.5 ? tokens.t3 : tokens.t2;

class MuxTextField extends StatelessWidget {
  const MuxTextField({
    super.key,
    this.controller,
    this.focusNode,
    this.label,
    this.hintText,
    this.helperText,
    this.errorText,
    this.initialValue,
    this.obscureText = false,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.maxLines = 1,
    this.minLines,
    this.maxLength,
    this.onChanged,
    this.onSubmitted,
    this.onTap,
    this.prefixIcon,
    this.suffixIcon,
    this.contentPadding,
    this.inputFormatters,
    this.textAlign = TextAlign.start,
    this.autocorrect = true,
    this.enableSuggestions = true,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? label;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final String? initialValue;
  final bool obscureText;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final int maxLines;
  final int? minLines;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final EdgeInsetsGeometry? contentPadding;
  final List<TextInputFormatter>? inputFormatters;
  final TextAlign textAlign;
  final bool autocorrect;
  final bool enableSuggestions;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final labelStyle = tokens.textSection.copyWith(
      color: enabled ? tokens.t2 : tokens.t4,
      fontWeight: FontWeight.w500,
    );

    Widget field = _MuxTextFieldBody(
      controller: controller,
      focusNode: focusNode,
      semanticsLabel: label,
      hintText: hintText,
      helperText: helperText,
      errorText: errorText,
      initialValue: initialValue,
      obscureText: obscureText,
      enabled: enabled,
      readOnly: readOnly,
      autofocus: autofocus,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      textCapitalization: textCapitalization,
      maxLines: maxLines,
      minLines: minLines,
      maxLength: maxLength,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      onTap: onTap,
      prefixIcon: prefixIcon,
      suffixIcon: suffixIcon,
      contentPadding: contentPadding,
      inputFormatters: inputFormatters,
      textAlign: textAlign,
      autocorrect: autocorrect,
      enableSuggestions: enableSuggestions,
    );

    if (label == null) return field;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: MuxSpacing.gapSm),
          child: ExcludeSemantics(child: Text(label!, style: labelStyle)),
        ),
        field,
      ],
    );
  }
}

class _MuxTextFieldBody extends StatefulWidget {
  const _MuxTextFieldBody({
    required this.controller,
    required this.focusNode,
    required this.semanticsLabel,
    required this.hintText,
    required this.helperText,
    required this.errorText,
    required this.initialValue,
    required this.obscureText,
    required this.enabled,
    required this.readOnly,
    required this.autofocus,
    required this.keyboardType,
    required this.textInputAction,
    required this.textCapitalization,
    required this.maxLines,
    required this.minLines,
    required this.maxLength,
    required this.onChanged,
    required this.onSubmitted,
    required this.onTap,
    required this.prefixIcon,
    required this.suffixIcon,
    required this.contentPadding,
    required this.inputFormatters,
    required this.textAlign,
    required this.autocorrect,
    required this.enableSuggestions,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String? semanticsLabel;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final String? initialValue;
  final bool obscureText;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final int maxLines;
  final int? minLines;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onTap;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final EdgeInsetsGeometry? contentPadding;
  final List<TextInputFormatter>? inputFormatters;
  final TextAlign textAlign;
  final bool autocorrect;
  final bool enableSuggestions;

  @override
  State<_MuxTextFieldBody> createState() => _MuxTextFieldBodyState();
}

class _MuxTextFieldBodyState extends State<_MuxTextFieldBody> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  bool _ownsController = false;
  bool _ownsFocusNode = false;

  @override
  void initState() {
    super.initState();
    _attach();
  }

  void _attach() {
    if (widget.controller != null) {
      _controller = widget.controller!;
      _ownsController = false;
    } else {
      _controller = TextEditingController(text: widget.initialValue);
      _ownsController = true;
    }
    if (widget.focusNode != null) {
      _focusNode = widget.focusNode!;
      _ownsFocusNode = false;
    } else {
      _focusNode = FocusNode();
      _ownsFocusNode = true;
    }
  }

  void _detach() {
    if (_ownsController) _controller.dispose();
    if (_ownsFocusNode) _focusNode.dispose();
  }

  @override
  void didUpdateWidget(covariant _MuxTextFieldBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller ||
        oldWidget.focusNode != widget.focusNode) {
      _detach();
      _attach();
    }
  }

  @override
  void dispose() {
    _detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final radius = BorderRadius.circular(MuxRadii.rCtl);
    final enabledBorder = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: tokens.l1, width: 1),
    );
    final focusedBorder = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: tokens.accentRing, width: 1),
    );
    final errorBorder = OutlineInputBorder(
      borderRadius: radius,
      borderSide: BorderSide(color: tokens.badInk, width: 1),
    );

    final textStyle = tokens.textSub.copyWith(
      color: widget.enabled ? tokens.t1 : tokens.t4,
      fontWeight: FontWeight.w400,
    );
    final hintStyle = tokens.textSub.copyWith(
      color: widget.enabled ? _placeholderInk(tokens) : tokens.t4,
      fontWeight: FontWeight.w400,
    );
    final metaStyle = tokens.textMeta.copyWith(color: tokens.t3);
    final errorStyle = tokens.textMeta.copyWith(color: tokens.badInk);

    final iconConstraints = const BoxConstraints(
      minWidth: MuxSizes.ctlH,
      minHeight: MuxSizes.ctlH,
    );

    final decoration = InputDecoration(
      filled: true,
      fillColor: tokens.bg1,
      isDense: true,
      constraints: const BoxConstraints(minHeight: MuxSizes.ctlH),
      contentPadding:
          widget.contentPadding ??
          const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: enabledBorder,
      enabledBorder: enabledBorder,
      focusedBorder: focusedBorder,
      disabledBorder: enabledBorder,
      errorBorder: errorBorder,
      focusedErrorBorder: errorBorder,
      counterText: '',
      hintText: widget.hintText,
      hintStyle: hintStyle,
      helperText: widget.helperText,
      errorText: widget.errorText,
      helperStyle: metaStyle,
      errorStyle: errorStyle,
      helperMaxLines: 3,
      errorMaxLines: 3,
      prefixIcon: widget.prefixIcon,
      suffixIcon: widget.suffixIcon,
      prefixIconConstraints: widget.prefixIcon == null ? null : iconConstraints,
      suffixIconConstraints: widget.suffixIcon == null ? null : iconConstraints,
    );

    final field = TextField(
      controller: _controller,
      focusNode: _focusNode,
      enabled: widget.enabled,
      readOnly: widget.readOnly,
      autofocus: widget.autofocus,
      obscureText: widget.obscureText,
      keyboardType: widget.keyboardType,
      textInputAction: widget.textInputAction,
      textCapitalization: widget.textCapitalization,
      maxLines: widget.maxLines,
      minLines: widget.minLines,
      maxLength: widget.maxLength,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      onTap: widget.onTap,
      inputFormatters: widget.inputFormatters,
      textAlign: widget.textAlign,
      autocorrect: widget.autocorrect,
      enableSuggestions: widget.enableSuggestions,
      style: textStyle,
      cursorColor: tokens.accent,
      decoration: decoration,
    );
    if (widget.semanticsLabel == null) return field;
    return Semantics(label: widget.semanticsLabel, child: field);
  }
}
