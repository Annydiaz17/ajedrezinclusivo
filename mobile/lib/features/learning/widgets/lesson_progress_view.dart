import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/accessible_card.dart';
import '../learning_messages.dart';
import '../progress/lesson_progress.dart';
import '../progress/progress_sync_status.dart';

class LessonProgressView extends StatelessWidget {
  const LessonProgressView({super.key, required this.progress});

  final LessonProgress progress;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final label = LearningMessages.progressSemantics(
      percent: progress.percent,
      completed: progress.completedCount,
      total: progress.totalSteps,
    );
    final fraction =
        progress.totalSteps <= 0 ? 0.0 : progress.percent / 100.0;

    return Semantics(
      container: true,
      liveRegion: true,
      label: label,
      child: AccessibleCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(LearningMessages.progressTitle, style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(
              LearningMessages.progressSteps(
                progress.completedCount,
                progress.totalSteps,
              ),
              style: textTheme.bodyLarge,
            ),
            Text(
              LearningMessages.progressPercent(progress.percent),
              style: textTheme.titleMedium,
            ),
            if (progress.ownerId.startsWith('user:') &&
                (progress.syncStatus == ProgressSyncStatus.pending ||
                    progress.syncStatus == ProgressSyncStatus.error)) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(progress.syncStatus.label, style: textTheme.bodyMedium),
            ],
            const SizedBox(height: AppSpacing.sm),
            ExcludeSemantics(
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 8,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
