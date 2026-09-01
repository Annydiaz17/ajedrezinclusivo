import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';

class AccessibleTextField extends StatelessWidget {
  const AccessibleTextField({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.maxLength = 500,
    this.enabled = true,
    this.onSubmitted,
    this.textInputAction = TextInputAction.send,
    this.obscureText = false,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final int maxLength;
  final bool enabled;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction textInputAction;
  final bool obscureText;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      textField: true,
      label: label,
      hint: hint,
      enabled: enabled,
      child: TextField(
        controller: controller,
        enabled: enabled,
        obscureText: obscureText,
        keyboardType: keyboardType,
        maxLength: maxLength,
        maxLines: obscureText ? 1 : 3,
        minLines: 1,
        textInputAction: textInputAction,
        onSubmitted: enabled ? onSubmitted : null,
        style: textTheme.bodyLarge?.copyWith(color: palette.ink),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          alignLabelWithHint: true,
          counterText: '',
          filled: true,
          fillColor: palette.surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            borderSide: BorderSide(
              color: palette.border,
              width: palette.cardBorderWidth,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            borderSide: BorderSide(
              color: palette.border,
              width: palette.cardBorderWidth,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            borderSide: BorderSide(
              color: palette.selectedBorder,
              width: palette.cardBorderWidth + 1,
            ),
          ),
        ),
      ),
    );
  }
}
