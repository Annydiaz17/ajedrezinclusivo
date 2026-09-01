import 'learning_enums.dart';
import 'learning_lesson_step.dart';

class LearningLesson {
  const LearningLesson({
    required this.id,
    required this.slug,
    required this.title,
    required this.description,
    required this.level,
    required this.order,
    required this.estimatedMinutes,
    required this.isPublished,
    required this.createdAt,
    required this.updatedAt,
    this.steps = const [],
  });

  final String id;
  final String slug;
  final String title;
  final String description;
  final LearningLevel level;
  final int order;
  final int estimatedMinutes;
  final bool isPublished;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<LearningLessonStep> steps;

  String get levelLabel => learningLevelLabel(level);

  /// Etiqueta lista para Semantics / TTS (sin narrar todavía).
  String get semanticLabel =>
      '$title. Nivel $levelLabel. Duración estimada: $estimatedMinutes minutos. $description';

  factory LearningLesson.fromJson(Map<String, dynamic> json) {
    final stepsRaw = json['steps'];
    return LearningLesson(
      id: json['id'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      level: learningLevelFromApi(json['level'] as String?),
      order: (json['order'] as num?)?.toInt() ?? 0,
      estimatedMinutes: (json['estimatedMinutes'] as num?)?.toInt() ?? 0,
      isPublished: json['isPublished'] == true,
      createdAt: _parseDate(json['createdAt']) ?? DateTime.fromMillisecondsSinceEpoch(0),
      updatedAt: _parseDate(json['updatedAt']) ?? DateTime.fromMillisecondsSinceEpoch(0),
      steps: stepsRaw is List
          ? stepsRaw
              .whereType<Map<dynamic, dynamic>>()
              .map(
                (item) => LearningLessonStep.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList(growable: false)
          : const [],
    );
  }
}

DateTime? _parseDate(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  return DateTime.tryParse(value);
}
