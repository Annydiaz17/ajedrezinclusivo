import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../features/chess/chess_board.dart';
import '../../../shared/widgets/accessible_button.dart';
import '../../../shared/widgets/accessible_card.dart';
import '../exercises/exercise_option.dart';
import '../exercises/exercise_result.dart';
import '../exercises/exercise_type.dart';
import '../exercises/lesson_exercise.dart';
import '../learning_messages.dart';
import '../services/lesson_position_parser.dart';

class LessonExerciseView extends StatelessWidget {
  const LessonExerciseView({
    super.key,
    required this.exercise,
    required this.selectedOptionId,
    required this.result,
    required this.onSelect,
    required this.onSubmit,
    required this.onContinue,
  });

  final LessonExercise exercise;
  final String? selectedOptionId;
  final ExerciseResult? result;
  final ValueChanged<String> onSelect;
  final VoidCallback onSubmit;
  final VoidCallback onContinue;

  bool get _locked => result != null;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final heading = exercise.type == ExerciseType.trueFalse
        ? LearningMessages.quizTitle
        : LearningMessages.exerciseTitle;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(heading, style: textTheme.titleLarge),
        ),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          container: true,
          label: LearningMessages.exerciseQuestionSemantics,
          child: Text(exercise.question, style: textTheme.bodyLarge),
        ),
        if (exercise.hasBoard) ...[
          const SizedBox(height: AppSpacing.md),
          _Board(fen: exercise.positionFen!),
        ],
        const SizedBox(height: AppSpacing.md),
        for (final option in exercise.options) ...[
          _OptionButton(
            option: option,
            selected: selectedOptionId == option.id,
            locked: _locked,
            onSelect: onSelect,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        if (result != null) ...[
          const SizedBox(height: AppSpacing.md),
          Semantics(
            liveRegion: true,
            label: result!.semanticLabel,
            child: AccessibleCard(
              semanticLabel: result!.isCorrect
                  ? 'Respuesta correcta'
                  : 'Respuesta incorrecta',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        result!.isCorrect
                            ? Icons.check_circle
                            : Icons.cancel,
                        size: 24,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          result!.feedback,
                          style: textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(result!.explanation, style: textTheme.bodyLarge),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AccessibleButton(
            label: LearningMessages.exerciseContinue,
            semanticLabel: LearningMessages.exerciseContinueSemantics,
            onPressed: onContinue,
          ),
        ] else ...[
          const SizedBox(height: AppSpacing.md),
          AccessibleButton(
            label: LearningMessages.exerciseSubmit,
            semanticLabel: LearningMessages.exerciseSubmit,
            onPressed: selectedOptionId == null ? null : onSubmit,
          ),
        ],
      ],
    );
  }
}

class _OptionButton extends StatelessWidget {
  const _OptionButton({
    required this.option,
    required this.selected,
    required this.locked,
    required this.onSelect,
  });

  final ExerciseOption option;
  final bool selected;
  final bool locked;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return AccessibleButton(
      label: option.label,
      variant: selected
          ? AccessibleButtonVariant.primary
          : AccessibleButtonVariant.secondary,
      semanticLabel: option.semanticLabel,
      onPressed: locked ? null : () => onSelect(option.id),
    );
  }
}

class _Board extends StatelessWidget {
  const _Board({required this.fen});

  final String fen;

  @override
  Widget build(BuildContext context) {
    final position = const LessonPositionParser().tryParse(fen);
    if (position == null) {
      return Text(
        LearningMessages.positionUnavailable,
        style: Theme.of(context).textTheme.bodyLarge,
      );
    }
    return Semantics(
      label: 'Tablero educativo. Solo visual. No se pueden mover las piezas.',
      child: AspectRatio(
        aspectRatio: 1,
        child: ChessBoard(position: position, interactive: false),
      ),
    );
  }
}
