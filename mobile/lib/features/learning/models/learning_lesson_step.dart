import 'learning_enums.dart';

class LearningLessonStep {
  const LearningLessonStep({
    required this.id,
    required this.lessonId,
    required this.order,
    required this.type,
    required this.title,
    required this.instruction,
    required this.content,
    this.positionFen,
    this.expectedFrom,
    this.expectedTo,
    this.explanation,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String lessonId;
  final int order;
  final LessonStepType type;
  final String title;
  final String instruction;
  final String content;
  final String? positionFen;
  final String? expectedFrom;
  final String? expectedTo;
  final String? explanation;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  String get semanticLabel {
    final extra = explanation == null || explanation!.isEmpty
        ? ''
        : ' $explanation';
    return '$title. $instruction $content$extra';
  }

  factory LearningLessonStep.fromJson(Map<String, dynamic> json) {
    return LearningLessonStep(
      id: json['id'] as String? ?? '',
      lessonId: json['lessonId'] as String? ?? '',
      order: (json['order'] as num?)?.toInt() ?? 0,
      type: lessonStepTypeFromApi(json['type'] as String?),
      title: json['title'] as String? ?? '',
      instruction: json['instruction'] as String? ?? '',
      content: json['content'] as String? ?? '',
      positionFen: json['positionFen'] as String?,
      expectedFrom: json['expectedFrom'] as String?,
      expectedTo: json['expectedTo'] as String?,
      explanation: json['explanation'] as String?,
      createdAt: _parseDate(json['createdAt']),
      updatedAt: _parseDate(json['updatedAt']),
    );
  }
}

DateTime? _parseDate(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  return DateTime.tryParse(value);
}
