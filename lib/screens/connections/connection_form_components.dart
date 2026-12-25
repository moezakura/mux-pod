import 'package:flutter/material.dart';

import '../../theme/mux_tokens.dart';
import '../../widgets/mux_text_field.dart';

class ConnectionTextField extends StatelessWidget {
  const ConnectionTextField({
    super.key,
    required this.controller,
    this.hintText,
    this.keyboardType,
    this.validator,
    this.onChanged,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
  });

  final TextEditingController controller;
  final String? hintText;
  final TextInputType? keyboardType;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;

  @override
  Widget build(BuildContext context) {
    return FormField<String>(
      initialValue: controller.text,
      validator: (_) => validator?.call(controller.text),
      builder: (field) {
        return MuxTextField(
          controller: controller,
          hintText: hintText,
          keyboardType: keyboardType,
          obscureText: obscureText,
          prefixIcon: prefixIcon,
          suffixIcon: suffixIcon,
          errorText: field.errorText,
          onChanged: (value) {
            field.didChange(value);
            onChanged?.call(value);
          },
        );
      },
    );
  }
}

class ConnectionSectionHeader extends StatelessWidget {
  const ConnectionSectionHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: tokens.textSection.copyWith(color: tokens.t3),
        ),
      ),
    );
  }
}

class ConnectionFieldLabel extends StatelessWidget {
  const ConnectionFieldLabel({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    return Text(label, style: tokens.textSection.copyWith(color: tokens.t2));
  }
}
