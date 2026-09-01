class ExerciseResult {
  const ExerciseResult({
    required this.isCorrect,
    required this.selectedAnswer,
    required this.correctAnswer,
    required this.feedback,
    required this.explanation,
  });

  final bool isCorrect;
  final String selectedAnswer;
  final String correctAnswer;
  final String feedback;
  final String explanation;

  String get semanticLabel => isCorrect
      ? 'Respuesta correcta. $feedback. $explanation'
      : 'Respuesta incorrecta. $feedback. $explanation';
}
