import 'dart:convert';

import 'lesson_progress.dart';
import 'lesson_progress_store.dart';

abstract class LessonProgressRepository {
  Future<LessonProgress?> load({
    required String ownerId,
    required String lessonId,
  });

  Future<void> save(LessonProgress progress);
}

/// Progreso local offline. Sin HTTP, Gemini ni backend.
class LocalLessonProgressRepository implements LessonProgressRepository {
  LocalLessonProgressRepository(this._store);

  static const _prefix = 'lesson_progress.';

  final LessonProgressStore _store;

  static String storageKey({
    required String ownerId,
    required String lessonId,
  }) =>
      '$_prefix$ownerId.$lessonId';

  @override
  Future<LessonProgress?> load({
    required String ownerId,
    required String lessonId,
  }) async {
    if (lessonId.isEmpty) return null;
    final raw = await _store.read(
      storageKey(ownerId: ownerId, lessonId: lessonId),
    );
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final progress = LessonProgress.fromJson(
        Map<String, dynamic>.from(decoded),
      );
      if (progress.lessonId.isEmpty) return null;
      return progress;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(LessonProgress progress) async {
    if (progress.lessonId.isEmpty) return;
    await _store.write(
      storageKey(ownerId: progress.ownerId, lessonId: progress.lessonId),
      jsonEncode(progress.toJson()),
    );
  }
}
