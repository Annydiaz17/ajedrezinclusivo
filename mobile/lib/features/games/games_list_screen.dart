import 'package:flutter/material.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_tokens.dart';
import '../../models/game_setup.dart';
import '../../shared/widgets/accessible_button.dart';
import '../../shared/widgets/accessible_card.dart';
import '../../shared/widgets/main_layout.dart';
import 'game_scope.dart';
import 'models/game.dart';

class GamesListScreen extends StatefulWidget {
  const GamesListScreen({super.key});

  @override
  State<GamesListScreen> createState() => _GamesListScreenState();
}

class _GamesListScreenState extends State<GamesListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      GameScope.maybeOf(context)?.loadGames();
    });
  }

  @override
  Widget build(BuildContext context) {
    final games = GameScope.of(context);
    final textTheme = Theme.of(context).textTheme;

    return MainLayout(
      title: 'Mis partidas',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageTitle('Mis partidas'),
          const SizedBox(height: AppSpacing.md),
          if (games.loading && games.games.isEmpty)
            Semantics(
              liveRegion: true,
              label: 'Cargando partidas',
              child: const Center(child: CircularProgressIndicator()),
            )
          else if (games.errorMessage != null && games.games.isEmpty)
            Semantics(
              liveRegion: true,
              label: games.errorMessage,
              child: AccessibleCard(
                child: Text(games.errorMessage!, style: textTheme.bodyLarge),
              ),
            )
          else if (games.games.isEmpty) ...[
            Semantics(
              liveRegion: true,
              label: 'Todavía no tienes partidas guardadas.',
              child: AccessibleCard(
                child: Text(
                  'Todavía no tienes partidas guardadas.',
                  style: textTheme.bodyLarge,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            AccessibleButton(
              icon: Icons.play_arrow,
              label: 'Jugar una partida',
              semanticHint: 'Abre la preparación de una nueva partida',
              onPressed: () =>
                  Navigator.of(context).pushNamed(AppRoutes.newGame),
            ),
          ] else ...[
            _GameSection(
              title: 'Partidas activas',
              items: games.activeGames,
            ),
            _GameSection(
              title: 'Partidas terminadas',
              items: games.finishedGames,
            ),
            _GameSection(
              title: 'Partidas abandonadas',
              items: games.abandonedGames,
            ),
            if (games.hasMore) ...[
              const SizedBox(height: AppSpacing.xl),
              AccessibleButton(
                icon: Icons.expand_more,
                label: 'Cargar más',
                variant: AccessibleButtonVariant.secondary,
                semanticHint: 'Carga la siguiente página de partidas',
                onPressed: games.loadingMore ? null : games.loadMoreGames,
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _GameSection extends StatelessWidget {
  const _GameSection({required this.title, required this.items});

  final String title;
  final List<Game> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpacing.lg),
        SectionTitle(title),
        const SizedBox(height: AppSpacing.sm),
        for (final game in items) ...[
          AccessibleCard(
            semanticLabel:
                'Partida. Color ${game.playerColorLabel}. '
                'Dificultad ${game.difficulty.label}. '
                'Estado ${game.statusLabel}. '
                'Resultado ${game.outcomeLabel}. '
                '${game.moveCount} movimientos. '
                'Fecha ${game.formattedDate}.',
            onTap: () => Navigator.of(context).pushNamed(
              AppRoutes.gameDetail(game.id),
            ),
            semanticHint: 'Abre el detalle de la partida',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${game.playerColorLabel} · ${game.difficulty.label}',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text('Estado: ${game.statusLabel}', style: textTheme.bodyLarge),
                Text(
                  'Resultado: ${game.outcomeLabel}',
                  style: textTheme.bodyLarge,
                ),
                Text(
                  'Movimientos: ${game.moveCount}',
                  style: textTheme.bodyLarge,
                ),
                Text('Fecha: ${game.formattedDate}', style: textTheme.bodyLarge),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}
