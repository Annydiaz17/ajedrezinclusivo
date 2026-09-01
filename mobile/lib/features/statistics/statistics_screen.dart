import 'package:flutter/material.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_tokens.dart';
import '../../shared/widgets/accessible_button.dart';
import '../../shared/widgets/accessible_card.dart';
import '../../shared/widgets/main_layout.dart';
import 'statistics_messages.dart';
import 'statistics_scope.dart';
import 'widgets/statistics_cards.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      StatisticsScope.maybeOf(context)?.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final stats = StatisticsScope.of(context);
    final textTheme = Theme.of(context).textTheme;

    return MainLayout(
      title: 'Estadísticas',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageTitle(StatisticsMessages.title),
          const SizedBox(height: AppSpacing.sm),
          Semantics(
            label: StatisticsMessages.subtitle,
            child: Text(StatisticsMessages.subtitle, style: textTheme.bodyLarge),
          ),
          const SizedBox(height: AppSpacing.xl),
          if (stats.loading)
            Semantics(
              liveRegion: true,
              label: StatisticsMessages.loading,
              child: Column(
                children: [
                  const Center(child: CircularProgressIndicator()),
                  const SizedBox(height: AppSpacing.md),
                  Text(StatisticsMessages.loading, style: textTheme.bodyLarge),
                ],
              ),
            )
          else if (stats.hasError)
            Semantics(
              liveRegion: true,
              label: stats.errorMessage ?? StatisticsMessages.loadError,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AccessibleCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.error_outline, size: 28),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                stats.errorMessage ??
                                    StatisticsMessages.loadError,
                                style: textTheme.bodyLarge,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          StatisticsMessages.retryHint,
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AccessibleButton(
                    icon: Icons.refresh,
                    label: StatisticsMessages.retry,
                    semanticHint: 'Vuelve a pedir las estadísticas',
                    onPressed: stats.load,
                  ),
                ],
              ),
            )
          else if (stats.isEmpty)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  liveRegion: true,
                  label: StatisticsMessages.emptyTitle,
                  child: AccessibleCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.bar_chart, size: 28),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Text(
                                StatisticsMessages.emptyTitle,
                                style: textTheme.titleMedium,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          StatisticsMessages.emptyBody,
                          style: textTheme.bodyLarge,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),
                AccessibleButton(
                  icon: Icons.play_arrow,
                  label: StatisticsMessages.play,
                  semanticHint: 'Abre la preparación de una nueva partida',
                  onPressed: () =>
                      Navigator.of(context).pushNamed(AppRoutes.newGame),
                ),
              ],
            )
          else if (stats.statistics != null) ...[
            StatisticsSummaryCard(statistics: stats.statistics!),
            const SizedBox(height: AppSpacing.xl),
            const SectionTitle(StatisticsMessages.byColor),
            StatisticsColorCard(
              title: StatisticsMessages.white,
              stats: stats.statistics!.white,
            ),
            const SizedBox(height: AppSpacing.md),
            StatisticsColorCard(
              title: StatisticsMessages.black,
              stats: stats.statistics!.black,
            ),
            const SizedBox(height: AppSpacing.xl),
            StatisticsMovesCard(statistics: stats.statistics!),
          ],
        ],
      ),
    );
  }
}
