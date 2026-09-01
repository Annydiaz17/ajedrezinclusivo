import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';
import '../../models/board_coord.dart';
import '../../shared/widgets/accessible_card.dart';

/// Panel de información de selección del tablero.
class BoardSelectionPanel extends StatelessWidget {
  const BoardSelectionPanel({super.key, required this.selection});

  final BoardSelection selection;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final lines = <String>[];

    if (!selection.hasOrigin) {
      lines.add('Ninguna casilla seleccionada');
    } else if (!selection.hasDestination) {
      lines.add('Casilla seleccionada: ${selection.origin!.algebraic}');
    } else {
      lines.add('Origen: ${selection.origin!.algebraic}');
      lines.add('Destino: ${selection.destination!.algebraic}');
    }

    return AccessibleCard(
      semanticLabel: lines.join('. '),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Casilla seleccionada', style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.sm),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: Text(
                line,
                style: textTheme.bodyLarge?.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
