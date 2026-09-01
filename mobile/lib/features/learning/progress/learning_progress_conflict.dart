import '../models/user_lesson_progress.dart';
import 'lesson_progress.dart';
import 'progress_sync_status.dart';

class ProgressSyncPlan {
  const ProgressSyncPlan({
    required this.progress,
    required this.upload,
  });

  final LessonProgress progress;
  final bool upload;
}

/// Last-write-wins por `updatedAt`. Completado y pasos hechos no se reducen.
class LearningProgressConflict {
  LearningProgressConflict._();

  static int compareUpdatedAt(DateTime? local, DateTime? remote) {
    if (local == null && remote == null) return 0;
    if (local == null) return -1;
    if (remote == null) return 1;
    return local.toUtc().compareTo(remote.toUtc());
  }

  static ProgressSyncPlan resolve({
    required LessonProgress local,
    required UserLessonProgress remote,
    required String ownerId,
    required int totalSteps,
  }) {
    final total = _effectiveTotal(
      totalSteps: totalSteps,
      local: local,
      remote: remote,
    );
    final localHasProgress = local.completedCount > 0 ||
        local.currentIndex > 0 ||
        local.isCompleted;
    final remoteHasProgress = remote.isStarted;

    if (!remoteHasProgress && !localHasProgress) {
      return ProgressSyncPlan(
        progress: local.copyWith(
          totalSteps: total,
          syncStatus: ProgressSyncStatus.synced,
        ),
        upload: false,
      );
    }
    if (!remoteHasProgress && localHasProgress) {
      return ProgressSyncPlan(
        progress: local.copyWith(
          totalSteps: total,
          syncStatus: ProgressSyncStatus.pending,
        ),
        upload: true,
      );
    }
    if (remoteHasProgress && !localHasProgress) {
      return ProgressSyncPlan(
        progress: LessonProgress.fromRemote(
          remote,
          ownerId: ownerId,
          totalSteps: total,
        ),
        upload: false,
      );
    }

    final cmp = compareUpdatedAt(local.updatedAt, remote.updatedAt);
    final localWins =
        cmp > 0 || (cmp == 0 && local.completedCount >= remote.completedSteps);
    final mergedIds = _mergedCompletedIds(
      local: local,
      remote: remote,
      totalSteps: total,
    );

    if (localWins) {
      var progress = local.copyWith(
        completedStepIds: mergedIds,
        totalSteps: total,
        syncStatus: ProgressSyncStatus.pending,
      );
      if (local.isCompleted || remote.isCompleted) {
        progress = _ensureCompleted(progress, total);
      }
      return ProgressSyncPlan(progress: progress, upload: true);
    }

    var applied = LessonProgress.fromRemote(
      remote,
      ownerId: ownerId,
      totalSteps: total,
      extraCompletedIds: mergedIds,
    );
    if (local.isCompleted || remote.isCompleted) {
      applied = _ensureCompleted(applied, total);
    }
    final needsUpload = applied.completedCount > remote.completedSteps ||
        (applied.isCompleted && !remote.isCompleted);
    return ProgressSyncPlan(
      progress: applied.copyWith(
        syncStatus: needsUpload
            ? ProgressSyncStatus.pending
            : ProgressSyncStatus.synced,
      ),
      upload: needsUpload,
    );
  }

  static int _effectiveTotal({
    required int totalSteps,
    required LessonProgress local,
    required UserLessonProgress remote,
  }) {
    var total = totalSteps;
    if (local.totalSteps > total) total = local.totalSteps;
    if (remote.completedSteps > total) total = remote.completedSteps;
    if (remote.currentStep > total) total = remote.currentStep;
    return total < 1 ? 1 : total;
  }

  static Set<String> _mergedCompletedIds({
    required LessonProgress local,
    required UserLessonProgress remote,
    required int totalSteps,
  }) {
    final ids = {...local.completedStepIds};
    final target = remote.isCompleted && totalSteps > 0
        ? totalSteps
        : remote.completedSteps;
    var i = 0;
    while (ids.length < target) {
      ids.add('__remote_$i');
      i += 1;
    }
    return ids;
  }

  static LessonProgress _ensureCompleted(LessonProgress progress, int total) {
    if (progress.isCompleted || total <= 0) return progress;
    final ids = {...progress.completedStepIds};
    for (var i = 0; i < total; i++) {
      ids.add('__done_$i');
    }
    return progress.copyWith(completedStepIds: ids);
  }
}
