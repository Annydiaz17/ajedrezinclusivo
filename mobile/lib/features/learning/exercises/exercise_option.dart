class ExerciseOption {
  const ExerciseOption({
    required this.id,
    required this.label,
    String? value,
  }) : value = value ?? id;

  final String id;
  final String label;
  final String value;

  String get semanticLabel => 'Opción $label';
}
