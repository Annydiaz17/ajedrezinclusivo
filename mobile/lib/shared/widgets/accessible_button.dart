import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';

enum AccessibleButtonVariant { primary, secondary }

/// Botón accesible con área táctil amplia y semántica clara.
class AccessibleButton extends StatelessWidget {
  const AccessibleButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AccessibleButtonVariant.primary,
    this.icon,
    this.semanticLabel,
    this.semanticHint,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final AccessibleButtonVariant variant;
  final IconData? icon;
  final String? semanticLabel;
  final String? semanticHint;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final labelText = Text(label, textAlign: TextAlign.center);
    final child = icon == null
        ? labelText
        : Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 22),
              const SizedBox(width: AppSpacing.sm),
              Flexible(child: labelText),
            ],
          );

    final button = variant == AccessibleButtonVariant.primary
        ? FilledButton(onPressed: onPressed, child: child)
        : OutlinedButton(onPressed: onPressed, child: child);

    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: semanticLabel ?? label,
      hint: semanticHint,
      child: expand ? SizedBox(width: double.infinity, child: button) : button,
    );
  }
}

class AccessibleIconButton extends StatelessWidget {
  const AccessibleIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      enabled: onPressed != null,
      child: IconButton(
        icon: Icon(icon, size: 28),
        tooltip: tooltip,
        onPressed: onPressed,
        constraints: BoxConstraints(
          minWidth: AppSpacing.minTapTarget.width,
          minHeight: AppSpacing.minTapTarget.height,
        ),
      ),
    );
  }
}
