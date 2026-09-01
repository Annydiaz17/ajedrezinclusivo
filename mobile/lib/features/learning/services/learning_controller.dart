import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../../auth/services/auth_controller.dart';
import '../learning_messages.dart';
import '../models/exercise_attempt.dart';
import '../models/learning_enums.dart';
import '../models/learning_lesson.dart';
import '../models/user_lesson_progress.dart';
import '../progress/learning_progress_sync_service.dart';
import '../progress/lesson_progress.dart';
import '../progress/lesson_progress_repository.dart';
import '../progress/lesson_progress_store.dart';
import '../progress/progress_sync_status.dart';
import 'learning_service.dart';

/// Estado del catálogo, detalle y progreso. No mezcla Auth ni partidas.
class LearningController extends ChangeNotifier {
  LearningController({
    required this._service,
    required this._auth,
    LessonProgressRepository? localProgress,
    LearningProgressSyncService? progressSync,
  }) : _localProgress = localProgress ??
            LocalLessonProgressRepository(MemoryLessonProgressStore()) {
    _auth.addListener(_onAuthChanged);
    _sync = progressSync ??
        LearningProgressSyncService(api: _service, local: _localProgress);
  }

  final LearningService _service;
  final AuthController _auth;
  final LessonProgressRepository _localProgress;
  late final LearningProgressSyncService _sync;
  final Map<String, LessonProgress> _localCache = {};

  LearningViewState _catalogState = LearningViewState.idle;
  LearningViewState _detailState = LearningViewState.idle;
  LearningViewState _progressState = LearningViewState.idle;
  String? _errorMessage;
  String? _guestMessage;
  String? _syncMessage;
  String? _sessionMessage;
  List<LearningLesson> _lessons = const [];
  LearningLesson? _selected;
  List<UserLessonProgress> _progressList = const [];
  UserLessonProgress? _selectedProgress;
  ExerciseAttempt? _lastAttempt;

  LearningViewState get catalogState => _catalogState;
  LearningViewState get detailState => _detailState;
  LearningViewState get progressState => _progressState;
  bool get loading =>
      _catalogState == LearningViewState.loading ||
      _detailState == LearningViewState.loading ||
      _progressState == LearningViewState.loading;
  bool get loaded => _catalogState == LearningViewState.loaded;
  bool get hasError => _errorMessage != null;
  String? get errorMessage => _errorMessage;
  String? get guestMessage => _guestMessage;
  String? get syncMessage => _syncMessage;
  String? get sessionMessage => _sessionMessage;
  List<LearningLesson> get lessons => _lessons;
  LearningLesson? get selected => _selected;
  List<UserLessonProgress> get progressList => _progressList;
  UserLessonProgress? get selectedProgress => _selectedProgress;
  ExerciseAttempt? get lastAttempt => _lastAttempt;
  bool get canPersistProgress => _auth.isAuthenticated;
  String get progressOwnerId => LessonProgress.ownerIdFor(_auth);

  void _onAuthChanged() {
    _localCache.clear();
    if (!_auth.isAuthenticated) {
      _progressList = const [];
      _selectedProgress = null;
      _lastAttempt = null;
      _guestMessage = null;
      _syncMessage = null;
      _sessionMessage = null;
    }
    notifyListeners();
    // ignore: discarded_futures
    _hydrateLocal().then((_) {
      if (_auth.isAuthenticated) {
        // ignore: discarded_futures
        syncPendingProgress();
      }
    });
  }

  UserLessonProgress progressFor(String lessonId) {
    final local = _localCache[lessonId];
    if (local != null && local.status != LessonProgressStatus.notStarted) {
      return local.toUserLessonProgress();
    }
    for (final item in _progressList) {
      if (item.lessonId == lessonId) return item;
    }
    return UserLessonProgress.notStarted(lessonId);
  }

  LessonProgress localProgressFor(String lessonId, {required int totalSteps}) {
    final cached = _localCache[lessonId];
    if (cached != null) return cached.withTotalSteps(totalSteps);
    return LessonProgress.empty(
      lessonId: lessonId,
      ownerId: progressOwnerId,
      totalSteps: totalSteps,
    );
  }

  Future<LessonProgress> loadLocalProgress(
    String lessonId, {
    required int totalSteps,
  }) async {
    final loaded = await _localProgress.load(
      ownerId: progressOwnerId,
      lessonId: lessonId,
    );
    final progress = loaded == null
        ? LessonProgress.empty(
            lessonId: lessonId,
            ownerId: progressOwnerId,
            totalSteps: totalSteps,
          )
        : loaded.withTotalSteps(totalSteps);
    if (loaded != null) {
      _localCache[lessonId] = progress;
    }
    return progress;
  }

  Future<void> saveLocalProgress(LessonProgress progress) async {
    final pending = progress.copyWith(
      syncStatus: _auth.isAuthenticated
          ? ProgressSyncStatus.pending
          : ProgressSyncStatus.synced,
    );
    await _localProgress.save(pending);
    _localCache[pending.lessonId] = pending;
    notifyListeners();
    if (_auth.isAuthenticated) {
      // ignore: discarded_futures
      syncLessonProgress(pending.lessonId, totalSteps: pending.totalSteps);
    }
  }

  Future<void> syncLessonProgress(
    String lessonId, {
    required int totalSteps,
  }) async {
    if (!_auth.isAuthenticated) return;
    final result = await _sync.syncLesson(
      ownerId: progressOwnerId,
      lessonId: lessonId,
      totalSteps: totalSteps < 1 ? 1 : totalSteps,
    );
    _localCache[lessonId] = result.progress;
    if (result.progress.status != LessonProgressStatus.notStarted) {
      _upsertProgress(result.progress.toUserLessonProgress());
    }
    if (result.statusCode == 401) {
      _sessionMessage = LearningMessages.sessionUnavailable;
    } else if (result.failed) {
      _syncMessage = LearningMessages.syncOffline;
    } else if (result.progress.syncStatus == ProgressSyncStatus.pending) {
      _syncMessage = LearningMessages.syncPending;
    } else {
      _syncMessage = null;
    }
    notifyListeners();
  }

  Future<void> syncPendingProgress() async {
    if (!_auth.isAuthenticated) return;
    final ids = <String>{
      ..._lessons.map((lesson) => lesson.id),
      ..._localCache.keys,
    };
    for (final id in ids) {
      final local = _localCache[id];
      final total = local?.totalSteps ?? 1;
      await syncLessonProgress(id, totalSteps: total);
    }
  }

  Future<void> _hydrateLocal() async {
    if (_lessons.isEmpty) return;
    final owner = progressOwnerId;
    for (final lesson in _lessons) {
      final loaded = await _localProgress.load(
        ownerId: owner,
        lessonId: lesson.id,
      );
      if (loaded != null) {
        _localCache[lesson.id] = loaded;
      }
    }
    notifyListeners();
  }

  Future<void> loadCatalog() async {
    _catalogState = LearningViewState.loading;
    _errorMessage = null;
    _sessionMessage = null;
    notifyListeners();
    try {
      _lessons = await _service.getLessons();
      _catalogState = LearningViewState.loaded;
    } on ApiException catch (_) {
      _catalogState = LearningViewState.error;
      _errorMessage = LearningMessages.loadError;
      notifyListeners();
      return;
    } catch (_) {
      _catalogState = LearningViewState.error;
      _errorMessage = LearningMessages.loadError;
      notifyListeners();
      return;
    }
    if (_auth.isAuthenticated) {
      await _loadProgressQuietly();
    } else {
      _progressList = const [];
    }
    await _hydrateLocal();
    if (_auth.isAuthenticated) {
      await syncPendingProgress();
    }
    notifyListeners();
  }

  Future<void> loadLesson(String id) async {
    _detailState = LearningViewState.loading;
    _errorMessage = null;
    _selected = null;
    notifyListeners();
    try {
      _selected = await _service.getLesson(id);
      _detailState = LearningViewState.loaded;
    } on ApiException catch (_) {
      _detailState = LearningViewState.error;
      _errorMessage = LearningMessages.loadLessonError;
    } catch (_) {
      _detailState = LearningViewState.error;
      _errorMessage = LearningMessages.loadLessonError;
    }
    notifyListeners();
    if (_selected != null && _auth.isAuthenticated) {
      final cached = _localCache[id];
      final total = cached?.totalSteps ?? _selected!.steps.length;
      // ignore: discarded_futures
      syncLessonProgress(id, totalSteps: total < 1 ? 1 : total);
    }
  }

  Future<void> loadProgress() async {
    if (!_auth.isAuthenticated) {
      _progressList = const [];
      notifyListeners();
      return;
    }
    _progressState = LearningViewState.loading;
    _errorMessage = null;
    notifyListeners();
    await _loadProgressQuietly();
    if (_progressState != LearningViewState.error) {
      _progressState = LearningViewState.loaded;
    }
    notifyListeners();
  }

  Future<void> _loadProgressQuietly() async {
    try {
      _progressList = await _service.getProgress();
      _progressState = LearningViewState.loaded;
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        _sessionMessage = LearningMessages.sessionUnavailable;
        return;
      }
      _syncMessage = LearningMessages.syncFailed;
    } catch (_) {
      _syncMessage = LearningMessages.syncFailed;
    }
  }

  Future<UserLessonProgress?> startLesson(String lessonId) async {
    if (!_auth.isAuthenticated) {
      _guestMessage = LearningMessages.saveRequiresAccount;
      notifyListeners();
      return null;
    }
    _guestMessage = null;
    _sessionMessage = null;
    try {
      final progress = await _service.startLesson(lessonId);
      _selectedProgress = progress;
      _upsertProgress(progress);
      _progressState = LearningViewState.loaded;
      notifyListeners();
      return progress;
    } on ApiException catch (error) {
      _progressState = LearningViewState.error;
      if (error.statusCode == 401) {
        _sessionMessage = LearningMessages.sessionUnavailable;
      } else {
        _errorMessage = error.message;
      }
      notifyListeners();
      return null;
    }
  }

  Future<UserLessonProgress?> updateProgress({
    required String lessonId,
    required int currentStep,
    required int completedSteps,
  }) async {
    if (!_auth.isAuthenticated) {
      return null;
    }
    try {
      final progress = await _service.updateProgress(
        lessonId: lessonId,
        currentStep: currentStep,
        completedSteps: completedSteps,
      );
      _selectedProgress = progress;
      _upsertProgress(progress);
      _syncMessage = null;
      notifyListeners();
      return progress;
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        _sessionMessage = LearningMessages.sessionUnavailable;
      } else {
        _syncMessage = LearningMessages.syncFailed;
      }
      notifyListeners();
      return null;
    } catch (_) {
      _syncMessage = LearningMessages.syncFailed;
      notifyListeners();
      return null;
    }
  }

  Future<UserLessonProgress?> completeLesson(String lessonId) async {
    if (!_auth.isAuthenticated) {
      _guestMessage = LearningMessages.guestFinished;
      notifyListeners();
      return null;
    }
    try {
      final progress = await _service.completeLesson(lessonId);
      _selectedProgress = progress;
      _upsertProgress(progress);
      _syncMessage = null;
      notifyListeners();
      return progress;
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        _sessionMessage = LearningMessages.sessionUnavailable;
      } else {
        _syncMessage = LearningMessages.syncFailed;
      }
      notifyListeners();
      return null;
    }
  }

  Future<ExerciseAttemptResult?> recordExerciseAttempt({
    required String lessonId,
    required String stepId,
    required String attemptedFrom,
    required String attemptedTo,
    required bool isCorrect,
  }) async {
    if (!_auth.isAuthenticated) {
      _guestMessage = LearningMessages.saveRequiresAccount;
      notifyListeners();
      return null;
    }
    try {
      final result = await _service.recordExerciseAttempt(
        lessonId: lessonId,
        stepId: stepId,
        attemptedFrom: attemptedFrom,
        attemptedTo: attemptedTo,
        isCorrect: isCorrect,
      );
      _lastAttempt = result.attempt;
      _selectedProgress = result.progress;
      _upsertProgress(result.progress);
      notifyListeners();
      return result;
    } on ApiException catch (error) {
      _errorMessage = error.message;
      notifyListeners();
      return null;
    }
  }

  void _upsertProgress(UserLessonProgress progress) {
    final next = [..._progressList];
    final index = next.indexWhere((item) => item.lessonId == progress.lessonId);
    if (index >= 0) {
      next[index] = progress;
    } else {
      next.insert(0, progress);
    }
    _progressList = next;
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}
