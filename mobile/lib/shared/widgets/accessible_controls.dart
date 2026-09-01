import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';

/// Opción tipo radio accesible (selección exclusiva).
class AccessibleRadioOption<T> extends StatelessWidget {
  const AccessibleRadioOption({
    super.key,
    required this.value,
    required this.groupValue,
    required this.label,
    required this.onChanged,
    this.description,
  });

  final T value;
  final T groupValue;
  final String label;
  final String? description;
  final ValueChanged<T> onChanged;

  bool get selected => value == groupValue;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      selected: selected,
      button: true,
      label: label,
      hint: description ??
          (selected ? 'Seleccionado' : 'Tocar para seleccionar'),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onChanged(value),
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: double.infinity,
            constraints: BoxConstraints(
              minHeight: AppSpacing.minTapTarget.height,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: selected ? palette.surfaceMuted : palette.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(
                color: selected ? palette.selectedBorder : palette.border,
                width: selected
                    ? palette.cardBorderWidth + 1.5
                    : palette.cardBorderWidth,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  color: palette.ink,
                  size: 28,
                  semanticLabel: selected ? 'Seleccionado' : 'No seleccionado',
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight:
                              selected ? FontWeight.w800 : FontWeight.w600,
                        ),
                      ),
                      if (description != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(description!, style: textTheme.bodyMedium),
                      ],
                      if (selected) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Seleccionado',
                          style: textTheme.labelLarge?.copyWith(
                            color: palette.ink,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class AccessibleSwitch extends StatelessWidget {
  const AccessibleSwitch({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.description,
  });

  final String label;
  final String? description;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final textTheme = Theme.of(context).textTheme;
    final stateLabel = value ? 'Activado' : 'Desactivado';

    return Semantics(
      toggled: value,
      label: label,
      hint: description ?? 'Interruptor. Estado actual: $stateLabel',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => onChanged(!value),
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          child: Container(
            width: double.infinity,
            constraints: BoxConstraints(
              minHeight: AppSpacing.minTapTarget.height,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(
                color: palette.border,
                width: palette.cardBorderWidth,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: textTheme.titleMedium),
                      if (description != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(description!, style: textTheme.bodyMedium),
                      ],
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        stateLabel,
                        style: textTheme.labelLarge?.copyWith(
                          color: palette.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                ExcludeSemantics(
                  child: Switch(value: value, onChanged: onChanged),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
