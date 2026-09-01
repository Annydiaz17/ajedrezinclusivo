import 'package:flutter/material.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_tokens.dart';
import '../../models/game_setup.dart';
import '../../shared/widgets/accessible_button.dart';
import '../../shared/widgets/accessible_card.dart';
import '../../shared/widgets/accessible_controls.dart';
import '../../shared/widgets/main_layout.dart';

class NewGameScreen extends StatefulWidget {
  const NewGameScreen({super.key});

  @override
  State<NewGameScreen> createState() => _NewGameScreenState();
}

class _NewGameScreenState extends State<NewGameScreen> {
  PieceColorChoice _color = PieceColorChoice.white;
  DifficultyLevel _difficulty = DifficultyLevel.beginner;
  bool _starting = false;

  void _startGame() {
    if (_starting) return;
    setState(() => _starting = true);
    Navigator.of(context).pushNamed(
      AppRoutes.game,
      arguments: GameSetup(color: _color, difficulty: _difficulty),
    ).whenComplete(() {
      if (mounted) setState(() => _starting = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return MainLayout(
      title: 'Nueva partida',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageTitle('Preparar nueva partida'),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Elige el color y la dificultad. Jugarás contra Stockfish. '
            'Si eliges negras, la computadora moverá primero y el tablero '
            'se orientará con negras abajo.',
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.xxl),
          Text('Color', style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          for (final choice in PieceColorChoice.values) ...[
            AccessibleRadioOption<PieceColorChoice>(
              value: choice,
              groupValue: _color,
              label: choice.label,
              onChanged: (value) => setState(() => _color = value),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          const SizedBox(height: AppSpacing.xl),
          Text('Dificultad', style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          for (final level in DifficultyLevel.values) ...[
            AccessibleRadioOption<DifficultyLevel>(
              value: level,
              groupValue: _difficulty,
              label: level.label,
              onChanged: (value) => setState(() => _difficulty = value),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          const SizedBox(height: AppSpacing.xl),
          AccessibleCard(
            child: Text(
              'Resumen: ${_color.label}, nivel ${_difficulty.label}.',
              style: textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          AccessibleButton(
            icon: Icons.play_arrow,
            label: 'Comenzar partida',
            semanticHint: 'Abre la pantalla de partida con la configuración elegida',
            onPressed: _starting ? null : _startGame,
          ),
        ],
      ),
    );
  }
}
