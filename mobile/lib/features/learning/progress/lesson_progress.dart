import '../../auth/services/auth_controller.dart';
import '../models/learning_enums.dart';
import '../models/user_lesson_progress.dart';
import 'progress_sync_status.dart';

/// Progreso local de una lección. El porcentaje se calcula; no se almacena.
class LessonProgress {
  const LessonProgress({
    required this.lessonId,
    required this.ownerId,
    required this.currentIndex,
    required this.completedStepIds,
    required this.totalSteps,
    this.updatedAt,
    this.syncStatus = ProgressSyncStatus.pending,
  });

  static const guestOwner = 'guest';

  final String lessonId;
  final String ownerId;
  final int currentIndex;
  final Set<String> completedStepIds;
  final int totalSteps;
  final DateTime? updatedAt;
  final ProgressSyncStatus syncStatus;

  int get completedCount => completedStepIds.length;

  int get percent {
    if (totalSteps <= 0) return 0;
    final value = ((completedCount / totalSteps) * 100).round();
    return value.clamp(0, 100);
  }

  bool get isCompleted => totalSteps > 0 && completedCount >= totalSteps;

  LessonProgressStatus get status {
    if (isCompleted) return LessonProgressStatus.completed;
    if (completedCount == 0 && currentIndex <= 0) {
      return LessonProgressStatus.notStarted;
    }
    return LessonProgressStatus.inProgress;
  }

  static String ownerIdFor(AuthController auth) {
    if (!auth.isAuthenticated) return guestOwner;
    final id = auth.user?.id.trim() ?? '';
    return id.isEmpty ? 'user:session' : 'user:$id';
  }

  factory LessonProgress.empty({
    required String lessonId,
    required String ownerId,
    required int totalSteps,
  }) {
    return LessonProgress(
      lessonId: lessonId,
      ownerId: ownerId,
      currentIndex: 0,
      completedStepIds: const {},
      totalSteps: totalSteps,
    );
  }

  LessonProgress markStepCompleted(
    String stepId, {
    required int currentIndex,
    DateTime? now,
  }) {
    final next = {...completedStepIds, stepId};
    return LessonProgress(
      lessonId: lessonId,
      ownerId: ownerId,
      currentIndex: _clampIndex(currentIndex),
      completedStepIds: next,
      totalSteps: totalSteps,
      updatedAt: now ?? DateTime.now().toUtc(),
      syncStatus: ProgressSyncStatus.pending,
    );
  }

  LessonProgress moveTo(int index, {DateTime? now}) {
    return LessonProgress(
      lessonId: lessonId,
      ownerId: ownerId,
      currentIndex: _clampIndex(index),
      completedStepIds: completedStepIds,
      totalSteps: totalSteps,
      updatedAt: now ?? DateTime.now().toUtc(),
      syncStatus: ProgressSyncStatus.pending,
    );
  }

  int _clampIndex(int index) => _clampIndexFor(index, totalSteps);

  static int _clampIndexFor(int index, int totalSteps) {
    if (totalSteps <= 0) return 0;
    if (index < 0) return 0;
    if (index > totalSteps - 1) return totalSteps - 1;
    return index;
  }

  UserLessonProgress toUserLessonProgress() {
    return UserLessonProgress(
      lessonId: lessonId,
      status: status,
      currentStep: currentIndex + 1,
      completedSteps: completedCount,
      correctExercises: 0,
      incorrectExercises: 0,
      updatedAt: updatedAt,
      completedAt: isCompleted ? updatedAt : null,
    );
  }

  LessonProgress copyWith({
    int? currentIndex,
    Set<String>? completedStepIds,
    int? totalSteps,
    DateTime? updatedAt,
    ProgressSyncStatus? syncStatus,
  }) {
    return LessonProgress(
      lessonId: lessonId,
      ownerId: ownerId,
      currentIndex: currentIndex ?? this.currentIndex,
      completedStepIds: completedStepIds ?? this.completedStepIds,
      totalSteps: totalSteps ?? this.totalSteps,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  LessonProgress withTotalSteps(int totalSteps) {
    if (this.totalSteps == totalSteps) return this;
    return LessonProgress(
      lessonId: lessonId,
      ownerId: ownerId,
      currentIndex: _clampIndexFor(currentIndex, totalSteps),
      completedStepIds: completedStepIds,
      totalSteps: totalSteps,
      updatedAt: updatedAt,
      syncStatus: syncStatus,
    );
  }

  factory LessonProgress.fromRemote(
    UserLessonProgress remote, {
    required String ownerId,
    required int totalSteps,
    Set<String> extraCompletedIds = const {},
  }) {
    var index = remote.currentStep - 1;
    if (index < 0) index = 0;
    if (totalSteps > 0 && index > totalSteps - 1) {
      index = totalSteps - 1;
    }
    final ids = {...extraCompletedIds};
    final target = remote.isCompleted && totalSteps > 0
        ? totalSteps
        : remote.completedSteps;
    var i = 0;
    while (ids.length < target) {
      ids.add('__remote_$i');
      i += 1;
    }
    return LessonProgress(
      lessonId: remote.lessonId,
      ownerId: ownerId,
      currentIndex: index,
      completedStepIds: ids,
      totalSteps: totalSteps,
      updatedAt: remote.updatedAt,
      syncStatus: ProgressSyncStatus.synced,
    );
  }

  Map<String, dynamic> toJson() {
    final ids = completedStepIds.toList()..sort();
    return {
      'lessonId': lessonId,
      'ownerId': ownerId,
      'currentIndex': currentIndex,
      'completedStepIds': ids,
      'totalSteps': totalSteps,
      'updatedAt': updatedAt?.toIso8601String(),
      'syncStatus': syncStatus.name,
    };
  }

  factory LessonProgress.fromJson(Map<String, dynamic> json) {
    final rawIds = json['completedStepIds'];
    final ids = <String>{};
    if (rawIds is List) {
      for (final item in rawIds) {
        if (item is String && item.isNotEmpty) ids.add(item);
      }
    }
    return LessonProgress(
      lessonId: json['lessonId'] as String? ?? '',
      ownerId: json['ownerId'] as String? ?? guestOwner,
      currentIndex: (json['currentIndex'] as num?)?.toInt() ?? 0,
      completedStepIds: ids,
      totalSteps: (json['totalSteps'] as num?)?.toInt() ?? 0,
      updatedAt: _parseDate(json['updatedAt']),
      syncStatus: ProgressSyncStatusLabel.fromName(json['syncStatus'] as String?),
    );
  }
}

DateTime? _parseDate(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  return DateTime.tryParse(value);
}
