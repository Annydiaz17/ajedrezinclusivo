import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../features/chess/chess_board.dart';
import '../../../shared/widgets/accessible_card.dart';
import '../learning_messages.dart';
import '../models/learning_enums.dart';
import '../models/learning_lesson_step.dart';
import '../services/lesson_position_parser.dart';

class LessonStepView extends StatelessWidget {
  const LessonStepView({super.key, required this.step});

  final LearningLessonStep step;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(step.title, style: textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.md),
        if (step.instruction.isNotEmpty) ...[
          Text(step.instruction, style: textTheme.bodyLarge),
          const SizedBox(height: AppSpacing.md),
        ],
        AccessibleCard(
          semanticLabel: step.semanticLabel,
          child: _body(context),
        ),
      ],
    );
  }

  Widget _body(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    switch (step.type) {
      case LessonStepType.text:
        return Text(step.content, style: textTheme.bodyLarge);
      case LessonStepType.explanation:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(step.content, style: textTheme.bodyLarge),
            if (step.explanation != null && step.explanation!.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text(step.explanation!, style: textTheme.bodyLarge),
            ],
          ],
        );
      case LessonStepType.position:
        return _PositionBody(fen: step.positionFen, fallback: step.content);
      case LessonStepType.exercise:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(LearningMessages.exerciseTitle, style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(LearningMessages.exerciseUnavailable, style: textTheme.bodyLarge),
          ],
        );
      case LessonStepType.quiz:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(LearningMessages.quizTitle, style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.sm),
            Text(LearningMessages.quizUnavailable, style: textTheme.bodyLarge),
          ],
        );
    }
  }
}

class _PositionBody extends StatelessWidget {
  const _PositionBody({required this.fen, required this.fallback});

  final String? fen;
  final String fallback;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final position = const LessonPositionParser().tryParse(fen);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (fallback.isNotEmpty) ...[
          Text(fallback, style: textTheme.bodyLarge),
          const SizedBox(height: AppSpacing.md),
        ],
        if (position == null)
          Text(LearningMessages.positionUnavailable, style: textTheme.bodyLarge)
        else
          Semantics(
            label: 'Tablero educativo. Solo visual. No se pueden mover las piezas.',
            child: AspectRatio(
              aspectRatio: 1,
              child: ChessBoard(
                position: position,
                interactive: false,
              ),
            ),
          ),
      ],
    );
  }
}
