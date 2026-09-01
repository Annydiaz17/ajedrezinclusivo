import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../models/game_play_state.dart';
import '../../../shared/widgets/accessible_button.dart';

/// Diálogo accesible de promoción de peón.
Future<PromotionChoice?> showPromotionDialog(BuildContext context) {
  return showDialog<PromotionChoice>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      return AlertDialog(
        title: const Text('Promoción de peón'),
        content: SemanticsPromotionBody(
          onChoose: (choice) => Navigator.of(context).pop(choice),
        ),
      );
    },
  );
}

class SemanticsPromotionBody extends StatelessWidget {
  const SemanticsPromotionBody({super.key, required this.onChoose});

  final ValueChanged<PromotionChoice> onChoose;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: 'Elige la pieza de promoción',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Tu peón alcanzó la última fila. Elige la pieza.',
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final choice in PromotionChoice.values) ...[
            AccessibleButton(
              label: choice.label,
              semanticHint: 'Promocionar a ${choice.label}',
              onPressed: () => onChoose(choice),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}
