import '../../../core/network/api_client.dart';
import '../models/user_lesson_progress.dart';
import '../services/learning_service.dart';
import 'learning_progress_conflict.dart';
import 'lesson_progress.dart';
import 'lesson_progress_repository.dart';
import 'progress_sync_status.dart';

class LearningProgressSyncResult {
  const LearningProgressSyncResult({
    required this.progress,
    required this.uploaded,
    this.error,
    this.statusCode,
  });

  final LessonProgress progress;
  final bool uploaded;
  final String? error;
  final int? statusCode;

  bool get failed => error != null;
}

/// Sincroniza progreso autenticado. El invitado no se envía. Offline-first.
class LearningProgressSyncService {
  LearningProgressSyncService({
    required this._api,
    required this._local,
  });

  final LearningService _api;
  final LessonProgressRepository _local;
  final Map<String, Future<LearningProgressSyncResult>> _inflight = {};

  Future<LearningProgressSyncResult> syncLesson({
    required String ownerId,
    required String lessonId,
    required int totalSteps,
  }) async {
    final empty = LessonProgress.empty(
      lessonId: lessonId,
      ownerId: ownerId,
      totalSteps: totalSteps < 1 ? 1 : totalSteps,
    );
    if (!ownerId.startsWith('user:')) {
      final local = await _local.load(ownerId: ownerId, lessonId: lessonId);
      return LearningProgressSyncResult(
        progress: local ?? empty,
        uploaded: false,
      );
    }

    final key = '$ownerId.$lessonId';
    final pending = _inflight[key];
    if (pending != null) {
      await pending;
    }

    final run = _syncOnce(
      ownerId: ownerId,
      lessonId: lessonId,
      totalSteps: totalSteps < 1 ? 1 : totalSteps,
      empty: empty,
    );
    _inflight[key] = run;
    try {
      return await run;
    } finally {
      if (identical(_inflight[key], run)) {
        _inflight.remove(key);
      }
    }
  }

  Future<LearningProgressSyncResult> _syncOnce({
    required String ownerId,
    required String lessonId,
    required int totalSteps,
    required LessonProgress empty,
  }) async {
    final stored = await _local.load(ownerId: ownerId, lessonId: lessonId);
    final local = stored ?? empty;
    try {
      final remote = await _readRemote(lessonId);
      final plan = LearningProgressConflict.resolve(
        local: local,
        remote: remote,
        ownerId: ownerId,
        totalSteps: totalSteps,
      );
      var result = plan.progress;
      var uploaded = false;
      if (plan.upload) {
        result = result.copyWith(syncStatus: ProgressSyncStatus.syncing);
        await _local.save(result);
        await _upload(result);
        uploaded = true;
        result = result.copyWith(syncStatus: ProgressSyncStatus.synced);
      }
      if (_shouldPersist(stored: stored, progress: result, uploaded: uploaded)) {
        await _local.save(result);
      }
      return LearningProgressSyncResult(progress: result, uploaded: uploaded);
    } on ApiException catch (error) {
      return _fail(
        stored: stored,
        fallback: local,
        message: error.message,
        statusCode: error.statusCode,
      );
    } catch (_) {
      return _fail(
        stored: stored,
        fallback: local,
        message: 'network',
      );
    }
  }

  Future<UserLessonProgress> _readRemote(String lessonId) async {
    try {
      return await _api.getLessonProgress(lessonId);
    } on ApiException catch (error) {
      if (error.statusCode == 404) {
        return UserLessonProgress.notStarted(lessonId);
      }
      rethrow;
    }
  }

  Future<LearningProgressSyncResult> _fail({
    required LessonProgress? stored,
    required LessonProgress fallback,
    required String? message,
    int? statusCode,
  }) async {
    final kept = fallback.copyWith(syncStatus: ProgressSyncStatus.error);
    if (stored != null ||
        fallback.completedCount > 0 ||
        fallback.currentIndex > 0 ||
        fallback.isCompleted) {
      await _local.save(kept);
    }
    return LearningProgressSyncResult(
      progress: kept,
      uploaded: false,
      error: message ?? 'network',
      statusCode: statusCode,
    );
  }

  bool _shouldPersist({
    required LessonProgress? stored,
    required LessonProgress progress,
    required bool uploaded,
  }) {
    if (uploaded || stored != null) return true;
    return progress.completedCount > 0 ||
        progress.currentIndex > 0 ||
        progress.isCompleted;
  }

  Future<void> _upload(LessonProgress progress) async {
    final completed = progress.completedCount.clamp(0, progress.totalSteps).toInt();
    var currentStep = progress.currentIndex + 1;
    if (currentStep < 1) currentStep = 1;
    if (progress.totalSteps > 0 && currentStep > progress.totalSteps) {
      currentStep = progress.totalSteps;
    }
    await _api.startLesson(progress.lessonId);
    await _api.updateProgress(
      lessonId: progress.lessonId,
      currentStep: currentStep,
      completedSteps: completed,
    );
    if (progress.isCompleted) {
      await _api.completeLesson(progress.lessonId);
    }
  }
}
