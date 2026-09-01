import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/accessible_card.dart';
import '../models/game_statistics.dart';
import '../statistics_messages.dart';

class StatisticsSummaryCard extends StatelessWidget {
  const StatisticsSummaryCard({super.key, required this.statistics});

  final GameStatistics statistics;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AccessibleCard(
      semanticLabel:
          '${StatisticsMessages.countLabel(StatisticsMessages.games, statistics.totalGames)}. '
          '${StatisticsMessages.countLabel(StatisticsMessages.wins, statistics.wins)}. '
          '${StatisticsMessages.countLabel(StatisticsMessages.losses, statistics.losses)}. '
          '${StatisticsMessages.countLabel(StatisticsMessages.draws, statistics.draws)}. '
          '${StatisticsMessages.countLabel(StatisticsMessages.abandoned, statistics.abandoned)}. '
          '${StatisticsMessages.percentLabel(StatisticsMessages.winRate, statistics.winRate)}.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(StatisticsMessages.summary, style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          _Line(StatisticsMessages.games, '${statistics.totalGames}'),
          _Line(StatisticsMessages.wins, '${statistics.wins}'),
          _Line(StatisticsMessages.losses, '${statistics.losses}'),
          _Line(StatisticsMessages.draws, '${statistics.draws}'),
          _Line(StatisticsMessages.abandoned, '${statistics.abandoned}'),
          const SizedBox(height: AppSpacing.sm),
          _Line(StatisticsMessages.winRate, '${statistics.winRate}%'),
          _Line(StatisticsMessages.lossRate, '${statistics.lossRate}%'),
          _Line(StatisticsMessages.drawRate, '${statistics.drawRate}%'),
        ],
      ),
    );
  }
}

class StatisticsMovesCard extends StatelessWidget {
  const StatisticsMovesCard({super.key, required this.statistics});

  final GameStatistics statistics;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final average = StatisticsMessages.averageLabel(statistics.averageMoves);
    return AccessibleCard(
      semanticLabel:
          '${StatisticsMessages.moves}. '
          '${StatisticsMessages.countLabel(StatisticsMessages.totalMoves, statistics.totalMoves)}. '
          '${StatisticsMessages.averageMoves}: $average. '
          '${StatisticsMessages.longest}: ${statistics.longestGameMoves}. '
          '${StatisticsMessages.shortest}: ${statistics.shortestGameMoves}.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(StatisticsMessages.moves, style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          _Line(StatisticsMessages.totalMoves, '${statistics.totalMoves}'),
          _Line(StatisticsMessages.averageMoves, average),
          _Line(StatisticsMessages.longest, '${statistics.longestGameMoves}'),
          _Line(StatisticsMessages.shortest, '${statistics.shortestGameMoves}'),
        ],
      ),
    );
  }
}

class StatisticsColorCard extends StatelessWidget {
  const StatisticsColorCard({
    super.key,
    required this.title,
    required this.stats,
  });

  final String title;
  final ColorStatistics stats;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return AccessibleCard(
      semanticLabel:
          '$title. '
          '${StatisticsMessages.countLabel(StatisticsMessages.games, stats.games)}. '
          '${StatisticsMessages.countLabel(StatisticsMessages.wins, stats.wins)}. '
          '${StatisticsMessages.countLabel(StatisticsMessages.losses, stats.losses)}. '
          '${StatisticsMessages.countLabel(StatisticsMessages.draws, stats.draws)}. '
          '${StatisticsMessages.percentLabel(StatisticsMessages.winRate, stats.winRate)}.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: textTheme.titleMedium),
          const SizedBox(height: AppSpacing.md),
          _Line(StatisticsMessages.games, '${stats.games}'),
          _Line(StatisticsMessages.wins, '${stats.wins}'),
          _Line(StatisticsMessages.losses, '${stats.losses}'),
          _Line(StatisticsMessages.draws, '${stats.draws}'),
          _Line(StatisticsMessages.winRate, '${stats.winRate}%'),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(
        '$label: $value',
        style: Theme.of(context).textTheme.bodyLarge,
      ),
    );
  }
}
