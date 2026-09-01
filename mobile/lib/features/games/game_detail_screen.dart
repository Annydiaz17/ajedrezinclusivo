import 'package:flutter/material.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_tokens.dart';
import '../../models/game_setup.dart';
import '../../shared/widgets/accessible_button.dart';
import '../../shared/widgets/accessible_card.dart';
import '../../shared/widgets/main_layout.dart';
import 'game_scope.dart';
import 'models/game.dart';

class GameDetailScreen extends StatefulWidget {
  const GameDetailScreen({super.key, required this.gameId});

  final String gameId;

  @override
  State<GameDetailScreen> createState() => _GameDetailScreenState();
}

class _GameDetailScreenState extends State<GameDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      GameScope.maybeOf(context)?.loadGame(widget.gameId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final games = GameScope.of(context);
    final textTheme = Theme.of(context).textTheme;
    final game = games.selected;

    return MainLayout(
      title: 'Partida',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageTitle('Detalle de partida'),
          const SizedBox(height: AppSpacing.md),
          if (games.detailLoading)
            Semantics(
              liveRegion: true,
              label: 'Cargando partida',
              child: const Center(child: CircularProgressIndicator()),
            )
          else if (games.errorMessage != null)
            Semantics(
              liveRegion: true,
              label: games.errorMessage,
              child: AccessibleCard(
                child: Text(games.errorMessage!, style: textTheme.bodyLarge),
              ),
            )
          else if (game == null)
            AccessibleCard(
              child: Text(
                'No se pudo cargar la partida.',
                style: textTheme.bodyLarge,
              ),
            )
          else ...[
            AccessibleCard(
              semanticLabel:
                  'Estado ${game.statusLabel}. Color ${game.playerColorLabel}. '
                  'Dificultad ${game.difficulty.label}. Resultado ${game.outcomeLabel}. '
                  '${game.moveCount} movimientos. Fecha ${game.formattedDate}.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Line(label: 'Estado', value: game.statusLabel),
                  _Line(label: 'Color', value: game.playerColorLabel),
                  _Line(label: 'Dificultad', value: game.difficulty.label),
                  _Line(label: 'Resultado', value: game.outcomeLabel),
                  _Line(label: 'Movimientos', value: '${game.moveCount}'),
                  _Line(label: 'Fecha', value: game.formattedDate),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const SectionTitle('Posición'),
            AccessibleCard(
              child: Text(
                game.status == GameStatus.active
                    ? 'Posición actual: ${game.currentFen}'
                    : 'Posición final: ${game.finalFen ?? game.currentFen}',
                style: textTheme.bodyLarge,
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const SectionTitle('Movimientos'),
            AccessibleCard(
              semanticLabel: game.moves.isEmpty
                  ? 'Sin movimientos'
                  : 'Historial: ${game.historySan.join('. ')}',
              child: game.moves.isEmpty
                  ? Text('Aún no hay movimientos.', style: textTheme.bodyLarge)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final move in game.moves)
                          Padding(
                            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                            child: Text(
                              '${move.ply}. ${move.san}',
                              style: textTheme.bodyLarge,
                            ),
                          ),
                      ],
                    ),
            ),
            if (game.canContinue) ...[
              const SizedBox(height: AppSpacing.xl),
              AccessibleButton(
                icon: Icons.play_arrow,
                label: 'Continuar partida',
                semanticHint:
                    'Reanuda esta partida en el tablero desde la posición actual',
                onPressed: () {
                  games.attachExisting(game);
                  Navigator.of(context).pushNamed(
                    AppRoutes.game,
                    arguments: game.toResumeSetup(),
                  );
                },
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text('$label: $value', style: textTheme.bodyLarge),
    );
  }
}
