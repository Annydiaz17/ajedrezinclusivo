import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/accessible_button.dart';
import '../../../shared/widgets/accessible_card.dart';
import '../learning_messages.dart';
import '../models/learning_enums.dart';
import '../models/learning_lesson.dart';
import '../models/user_lesson_progress.dart';

class LessonCard extends StatelessWidget {
  const LessonCard({
    super.key,
    required this.lesson,
    required this.progress,
    required this.onAction,
  });

  final LearningLesson lesson;
  final UserLessonProgress progress;
  final VoidCallback onAction;

  IconData get _statusIcon => switch (progress.status) {
        LessonProgressStatus.notStarted => Icons.radio_button_unchecked,
        LessonProgressStatus.inProgress => Icons.timelapse,
        LessonProgressStatus.completed => Icons.check_circle,
      };

  String get actionLabel => switch (progress.status) {
        LessonProgressStatus.notStarted => LearningMessages.start,
        LessonProgressStatus.inProgress => LearningMessages.continueLesson,
        LessonProgressStatus.completed => LearningMessages.review,
      };

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final semantics = LearningMessages.lessonCardSemantics(
      title: lesson.title,
      level: lesson.levelLabel,
      status: progress.statusLabel,
      action: actionLabel,
      minutes: lesson.estimatedMinutes,
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AccessibleCard(
        semanticLabel: semantics,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(lesson.title, style: textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            Text(lesson.description, style: textTheme.bodyLarge),
            const SizedBox(height: AppSpacing.md),
            Text(
              '${LearningMessages.levelPrefix}: ${lesson.levelLabel}',
              style: textTheme.bodyLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              LearningMessages.durationLabel(lesson.estimatedMinutes),
              style: textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.xs),
            Semantics(
              label: 'Estado: ${progress.statusLabel}',
              child: Row(
                children: [
                  Icon(_statusIcon, size: 22),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      progress.statusLabel,
                      style: textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AccessibleButton(
              label: actionLabel,
              semanticLabel: 'Botón $actionLabel',
              semanticHint: 'Abre la lección ${lesson.title}',
              onPressed: onAction,
            ),
          ],
        ),
      ),
    );
  }
}
