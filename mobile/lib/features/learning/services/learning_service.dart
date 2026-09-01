import '../../../core/network/api_client.dart';
import '../models/exercise_attempt.dart';
import '../models/learning_lesson.dart';
import '../models/user_lesson_progress.dart';

/// HTTP educativo contra Express. Sin UI ni chess_controller.
class LearningService {
  LearningService(this._client);

  final ApiClient _client;

  Future<List<LearningLesson>> getLessons() async {
    final json = await _client.getJson('/api/learning/lessons');
    final raw = json['lessons'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<dynamic, dynamic>>()
        .map((item) => LearningLesson.fromJson(Map<String, dynamic>.from(item)))
        .toList(growable: false);
  }

  Future<LearningLesson> getLesson(String id) async {
    final json = await _client.getJson('/api/learning/lessons/$id');
    return _unwrapLesson(json);
  }

  Future<List<UserLessonProgress>> getProgress() async {
    final json = await _client.getJson(
      '/api/learning/progress',
      handleUnauthorized: false,
    );
    final raw = json['progress'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map<dynamic, dynamic>>()
        .map(
          (item) => UserLessonProgress.fromJson(Map<String, dynamic>.from(item)),
        )
        .toList(growable: false);
  }

  Future<UserLessonProgress> getLessonProgress(String lessonId) async {
    final json = await _client.getJson(
      '/api/learning/lessons/$lessonId/progress',
      handleUnauthorized: false,
    );
    return _unwrapProgress(json);
  }

  Future<UserLessonProgress> startLesson(String lessonId) async {
    final json = await _client.postJson(
      '/api/learning/lessons/$lessonId/start',
      {},
      handleUnauthorized: false,
    );
    return _unwrapProgress(json);
  }

  Future<UserLessonProgress> updateProgress({
    required String lessonId,
    required int currentStep,
    required int completedSteps,
  }) async {
    final json = await _client.putJson(
      '/api/learning/lessons/$lessonId/progress',
      {
        'currentStep': currentStep,
        'completedSteps': completedSteps,
      },
      handleUnauthorized: false,
    );
    return _unwrapProgress(json);
  }

  Future<UserLessonProgress> completeLesson(String lessonId) async {
    final json = await _client.postJson(
      '/api/learning/lessons/$lessonId/complete',
      {},
      handleUnauthorized: false,
    );
    return _unwrapProgress(json);
  }

  Future<ExerciseAttemptResult> recordExerciseAttempt({
    required String lessonId,
    required String stepId,
    required String attemptedFrom,
    required String attemptedTo,
    required bool isCorrect,
  }) async {
    final json = await _client.postJson(
      '/api/learning/lessons/$lessonId/steps/$stepId/attempt',
      {
        'attemptedFrom': attemptedFrom,
        'attemptedTo': attemptedTo,
        'isCorrect': isCorrect,
      },
    );
    final attemptRaw = json['attempt'];
    if (attemptRaw is! Map) {
      throw ApiException('La respuesta del intento no es válida.');
    }
    return ExerciseAttemptResult(
      attempt: ExerciseAttempt.fromJson(Map<String, dynamic>.from(attemptRaw)),
      progress: _unwrapProgress(json),
    );
  }

  LearningLesson _unwrapLesson(Map<String, dynamic> json) {
    final lesson = json['lesson'];
    if (lesson is! Map) {
      throw ApiException('La respuesta de lección no es válida.');
    }
    return LearningLesson.fromJson(Map<String, dynamic>.from(lesson));
  }

  UserLessonProgress _unwrapProgress(Map<String, dynamic> json) {
    final progress = json['progress'];
    if (progress is! Map) {
      throw ApiException('La respuesta de progreso no es válida.');
    }
    return UserLessonProgress.fromJson(Map<String, dynamic>.from(progress));
  }
}
