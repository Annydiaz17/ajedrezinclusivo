import 'package:flutter/material.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_tokens.dart';
import '../../features/auth/auth_scope.dart';
import '../../shared/widgets/accessible_button.dart';
import '../../shared/widgets/accessible_card.dart';
import '../../shared/widgets/main_layout.dart';
import '../learning/learning_messages.dart';
import '../learning/learning_scope.dart';
import '../learning/models/learning_enums.dart';
import '../learning/models/learning_lesson.dart';
import '../learning/services/learning_controller.dart';
import '../learning/widgets/lesson_card.dart';

class LearnScreen extends StatefulWidget {
  const LearnScreen({super.key});

  @override
  State<LearnScreen> createState() => _LearnScreenState();
}

class _LearnScreenState extends State<LearnScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      LearningScope.maybeOf(context)?.loadCatalog();
    });
  }

  @override
  Widget build(BuildContext context) {
    final learning = LearningScope.of(context);
    final textTheme = Theme.of(context).textTheme;

    return MainLayout(
      title: 'Aprender',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageTitle(LearningMessages.catalogTitle),
          const SizedBox(height: AppSpacing.sm),
          Semantics(
            label: LearningMessages.catalogSubtitle,
            child: Text(LearningMessages.catalogSubtitle, style: textTheme.bodyLarge),
          ),
          const SizedBox(height: AppSpacing.xl),
          if (learning.sessionMessage != null) ...[
            Semantics(
              liveRegion: true,
              label: learning.sessionMessage,
              child: AccessibleCard(
                child: Text(learning.sessionMessage!, style: textTheme.bodyLarge),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (learning.syncMessage != null) ...[
            Semantics(
              liveRegion: true,
              label: learning.syncMessage,
              child: AccessibleCard(
                child: Text(learning.syncMessage!, style: textTheme.bodyLarge),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          if (learning.catalogState == LearningViewState.loading &&
              learning.lessons.isEmpty)
            Semantics(
              liveRegion: true,
              label: LearningMessages.loadingLessons,
              child: Column(
                children: [
                  const Center(child: CircularProgressIndicator()),
                  const SizedBox(height: AppSpacing.md),
                  Text(LearningMessages.loadingLessons, style: textTheme.bodyLarge),
                ],
              ),
            )
          else if (learning.catalogState == LearningViewState.error)
            Semantics(
              liveRegion: true,
              label: LearningMessages.loadError,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AccessibleCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.error_outline, size: 28),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            LearningMessages.loadError,
                            style: textTheme.bodyLarge,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AccessibleButton(
                    icon: Icons.refresh,
                    label: LearningMessages.retry,
                    semanticHint: 'Vuelve a buscar las lecciones',
                    onPressed: learning.loadCatalog,
                  ),
                ],
              ),
            )
          else if (learning.lessons.isEmpty)
            Semantics(
              liveRegion: true,
              label: LearningMessages.emptyLessons,
              child: AccessibleCard(
                child: Text(
                  LearningMessages.emptyLessons,
                  style: textTheme.bodyLarge,
                ),
              ),
            )
          else
            for (final lesson in learning.lessons)
              LessonCard(
                lesson: lesson,
                progress: learning.progressFor(lesson.id),
                onAction: () => _openLesson(context, learning, lesson),
              ),
        ],
      ),
    );
  }

  Future<void> _openLesson(
    BuildContext context,
    LearningController learning,
    LearningLesson lesson,
  ) async {
    final authenticated = AuthScope.maybeOf(context)?.isAuthenticated ?? false;
    if (authenticated) {
      await learning.startLesson(lesson.id);
      if (!context.mounted) return;
    }
    await Navigator.of(context).pushNamed(AppRoutes.lesson(lesson.id));
    if (context.mounted) {
      await learning.loadCatalog();
    }
  }
}
