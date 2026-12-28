import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Labeled text field with inline error text and optional password toggle.
///
/// Pass [validator] to use it as a [TextFormField] inside a [Form].
/// Without [validator] it stays a plain [TextField] and shows [errorText].
class AppTextField extends StatefulWidget {
  const AppTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.errorText,
    this.validator,
    this.autovalidateMode,
    this.keyboardType,
    this.obscure = false,
    this.textInputAction,
    this.onChanged,
    this.onSubmitted,
    this.maxLines = 1,
    this.autofillHints,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final String? errorText;
  final FormFieldValidator<String>? validator;
  final AutovalidateMode? autovalidateMode;
  final TextInputType? keyboardType;
  final bool obscure;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final int maxLines;
  final Iterable<String>? autofillHints;

  @override
  State<AppTextField> createState() => _AppTextFieldState();
}

class _AppTextFieldState extends State<AppTextField> {
  late bool _obscure;

  @override
  void initState() {
    super.initState();
    _obscure = widget.obscure;
  }

  @override
  Widget build(BuildContext context) {
    final bool multiline = !widget.obscure && widget.maxLines > 1;
    final InputDecoration decoration = InputDecoration(
      hintText: widget.hint,
      errorText: widget.errorText,
      alignLabelWithHint: multiline,
      suffixIcon: widget.obscure
          ? IconButton(
              tooltip: _obscure ? 'Show password' : 'Hide password',
              onPressed: () => setState(() => _obscure = !_obscure),
              icon: Icon(
                _obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20,
                color: AppColors.plumMuted,
              ),
            )
          : null,
    );
    const TextStyle style = TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w500,
      color: AppColors.plum,
    );

    final Widget field = widget.validator != null
        ? TextFormField(
            controller: widget.controller,
            obscureText: widget.obscure ? _obscure : false,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            onChanged: widget.onChanged,
            onFieldSubmitted: widget.onSubmitted,
            autofillHints: widget.autofillHints,
            maxLines: multiline ? widget.maxLines : 1,
            minLines: multiline ? widget.maxLines : 1,
            style: style,
            validator: widget.validator,
            autovalidateMode: widget.autovalidateMode,
            decoration: decoration,
          )
        : TextField(
            controller: widget.controller,
            obscureText: widget.obscure ? _obscure : false,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            onChanged: widget.onChanged,
            onSubmitted: widget.onSubmitted,
            autofillHints: widget.autofillHints,
            maxLines: multiline ? widget.maxLines : 1,
            minLines: multiline ? widget.maxLines : 1,
            style: style,
            decoration: decoration,
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          widget.label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.plum,
          ),
        ),
        const SizedBox(height: 8),
        field,
      ],
    );
  }
}
