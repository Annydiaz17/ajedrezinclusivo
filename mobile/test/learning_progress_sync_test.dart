import 'dart:convert';

import 'package:ajedrez_inclusivo/core/network/api_client.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_controller.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_service.dart';
import 'package:ajedrez_inclusivo/features/auth/services/memory_token_store.dart';
import 'package:ajedrez_inclusivo/features/learning/models/learning_enums.dart';
import 'package:ajedrez_inclusivo/features/learning/models/user_lesson_progress.dart';
import 'package:ajedrez_inclusivo/features/learning/progress/learning_progress_conflict.dart';
import 'package:ajedrez_inclusivo/features/learning/progress/learning_progress_sync_service.dart';
import 'package:ajedrez_inclusivo/features/learning/progress/lesson_progress.dart';
import 'package:ajedrez_inclusivo/features/learning/progress/lesson_progress_repository.dart';
import 'package:ajedrez_inclusivo/features/learning/progress/lesson_progress_store.dart';
import 'package:ajedrez_inclusivo/features/learning/progress/progress_sync_status.dart';
import 'package:ajedrez_inclusivo/features/learning/services/learning_controller.dart';
import 'package:ajedrez_inclusivo/features/learning/services/learning_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _iso = '2026-08-31T12:00:00.000Z';

http.Response _json(Object body, [int status = 200]) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );
}

Map<String, dynamic> _progressJson({
  String id = 'p1',
  String lessonId = 'l1',
  String status = 'IN_PROGRESS',
  int currentStep = 1,
  int completedSteps = 0,
  String? updatedAt = _iso,
}) {
  return {
    'id': status == 'NOT_STARTED' ? null : id,
    'lessonId': lessonId,
    'status': status,
    'currentStep': currentStep,
    'completedSteps': completedSteps,
    'correctExercises': 0,
    'incorrectExercises': 0,
    'startedAt': status == 'NOT_STARTED' ? null : _iso,
    'completedAt': status == 'COMPLETED' ? updatedAt : null,
    'updatedAt': updatedAt,
  };
}

LessonProgress _local({
  String lessonId = 'l1',
  String ownerId = 'user:u1',
  int currentIndex = 0,
  Set<String> completed = const {},
  int total = 5,
  DateTime? updatedAt,
  ProgressSyncStatus syncStatus = ProgressSyncStatus.pending,
}) {
  return LessonProgress(
    lessonId: lessonId,
    ownerId: ownerId,
    currentIndex: currentIndex,
    completedStepIds: completed,
    totalSteps: total,
    updatedAt: updatedAt,
    syncStatus: syncStatus,
  );
}

UserLessonProgress _remote({
  String lessonId = 'l1',
  LessonProgressStatus status = LessonProgressStatus.inProgress,
  int currentStep = 1,
  int completedSteps = 0,
  DateTime? updatedAt,
}) {
  return UserLessonProgress(
    id: status == LessonProgressStatus.notStarted ? null : 'p1',
    lessonId: lessonId,
    status: status,
    currentStep: currentStep,
    completedSteps: completedSteps,
    correctExercises: 0,
    incorrectExercises: 0,
    startedAt: status == LessonProgressStatus.notStarted ? null : updatedAt,
    completedAt:
        status == LessonProgressStatus.completed ? updatedAt : null,
    updatedAt: updatedAt,
  );
}

LearningService _service(MockClient client) {
  return LearningService(
    ApiClient(client: client, baseUrl: 'http://localhost:3001')
      ..authToken = 'token',
  );
}

void main() {
  final early = DateTime.utc(2026, 8, 30, 10);
  final late = DateTime.utc(2026, 8, 31, 12);

  group('LearningProgressConflict', () {
    test('local más reciente se sube', () {
      final plan = LearningProgressConflict.resolve(
        local: _local(
          currentIndex: 2,
          completed: {'s1', 's2'},
          updatedAt: late,
        ),
        remote: _remote(
          currentStep: 1,
          completedSteps: 1,
          updatedAt: early,
        ),
        ownerId: 'user:u1',
        totalSteps: 5,
      );
      expect(plan.upload, isTrue);
      expect(plan.progress.currentIndex, 2);
      expect(plan.progress.completedCount, greaterThanOrEqualTo(2));
    });

    test('remoto más reciente se aplica en local', () {
      final plan = LearningProgressConflict.resolve(
        local: _local(
          currentIndex: 1,
          completed: {'s1'},
          updatedAt: early,
        ),
        remote: _remote(
          currentStep: 4,
          completedSteps: 3,
          updatedAt: late,
        ),
        ownerId: 'user:u1',
        totalSteps: 5,
      );
      expect(plan.upload, isFalse);
      expect(plan.progress.currentIndex, 3);
      expect(plan.progress.completedCount, greaterThanOrEqualTo(3));
      expect(plan.progress.syncStatus, ProgressSyncStatus.synced);
    });

    test('mismo timestamp es determinista y no pierde pasos', () {
      final plan = LearningProgressConflict.resolve(
        local: _local(
          currentIndex: 2,
          completed: {'s1', 's2'},
          updatedAt: late,
        ),
        remote: _remote(
          currentStep: 3,
          completedSteps: 3,
          updatedAt: late,
        ),
        ownerId: 'user:u1',
        totalSteps: 5,
      );
      expect(plan.progress.completedCount, greaterThanOrEqualTo(3));
    });

    test('progreso completado no se reduce', () {
      final plan = LearningProgressConflict.resolve(
        local: _local(
          currentIndex: 4,
          completed: {'s1', 's2', 's3', 's4', 's5'},
          updatedAt: late,
        ),
        remote: _remote(
          status: LessonProgressStatus.inProgress,
          currentStep: 2,
          completedSteps: 1,
          updatedAt: early,
        ),
        ownerId: 'user:u1',
        totalSteps: 5,
      );
      expect(plan.progress.isCompleted, isTrue);
      expect(plan.upload, isTrue);
    });
  });

  group('LearningProgressSyncService', () {
    test('invitado no llama HTTP', () async {
      var called = false;
      final repo = LocalLessonProgressRepository(MemoryLessonProgressStore());
      await repo.save(
        _local(ownerId: LessonProgress.guestOwner, completed: {'s1'}),
      );
      final sync = LearningProgressSyncService(
        api: _service(
          MockClient((request) async {
            called = true;
            return _json({'progress': _progressJson()});
          }),
        ),
        local: repo,
      );
      final result = await sync.syncLesson(
        ownerId: LessonProgress.guestOwner,
        lessonId: 'l1',
        totalSteps: 5,
      );
      expect(called, isFalse);
      expect(result.uploaded, isFalse);
      expect(result.progress.completedCount, 1);
    });

    test('local → remoto sube el progreso pendiente', () async {
      final paths = <String>[];
      final repo = LocalLessonProgressRepository(MemoryLessonProgressStore());
      await repo.save(
        _local(currentIndex: 1, completed: {'s1'}, updatedAt: late),
      );
      final sync = LearningProgressSyncService(
        api: _service(
          MockClient((request) async {
            paths.add('${request.method} ${request.url.path}');
            if (request.method == 'GET') {
              return _json({
                'progress': _progressJson(status: 'NOT_STARTED', currentStep: 0),
              });
            }
            if (request.url.path.endsWith('/start')) {
              return _json({'progress': _progressJson()});
            }
            if (request.method == 'PUT') {
              final body = jsonDecode(request.body) as Map<String, dynamic>;
              expect(body['currentStep'], 2);
              expect(body['completedSteps'], 1);
              return _json({
                'progress': _progressJson(currentStep: 2, completedSteps: 1),
              });
            }
            return _json({'message': 'no'}, 404);
          }),
        ),
        local: repo,
      );
      final result = await sync.syncLesson(
        ownerId: 'user:u1',
        lessonId: 'l1',
        totalSteps: 5,
      );
      expect(result.uploaded, isTrue);
      expect(result.failed, isFalse);
      expect(result.progress.syncStatus, ProgressSyncStatus.synced);
      expect(paths, contains('POST /api/learning/lessons/l1/start'));
      expect(paths, contains('PUT /api/learning/lessons/l1/progress'));
    });

    test('remoto → local restaura el avance de otro dispositivo', () async {
      final repo = LocalLessonProgressRepository(MemoryLessonProgressStore());
      final sync = LearningProgressSyncService(
        api: _service(
          MockClient((request) async {
            expect(request.method, 'GET');
            return _json({
              'progress': _progressJson(
                status: 'IN_PROGRESS',
                currentStep: 4,
                completedSteps: 3,
                updatedAt: late.toIso8601String(),
              ),
            });
          }),
        ),
        local: repo,
      );
      final result = await sync.syncLesson(
        ownerId: 'user:u1',
        lessonId: 'l1',
        totalSteps: 5,
      );
      expect(result.uploaded, isFalse);
      expect(result.progress.currentIndex, 3);
      expect(result.progress.completedCount, 3);
      final stored = await repo.load(ownerId: 'user:u1', lessonId: 'l1');
      expect(stored!.completedCount, 3);
    });

    test('error de red conserva el progreso local', () async {
      final repo = LocalLessonProgressRepository(MemoryLessonProgressStore());
      await repo.save(
        _local(currentIndex: 2, completed: {'s1', 's2'}, updatedAt: late),
      );
      final sync = LearningProgressSyncService(
        api: _service(
          MockClient((request) async {
            throw Exception('socket');
          }),
        ),
        local: repo,
      );
      final result = await sync.syncLesson(
        ownerId: 'user:u1',
        lessonId: 'l1',
        totalSteps: 5,
      );
      expect(result.failed, isTrue);
      expect(result.uploaded, isFalse);
      expect(result.progress.completedCount, 2);
      expect(result.progress.syncStatus, ProgressSyncStatus.error);
      final stored = await repo.load(ownerId: 'user:u1', lessonId: 'l1');
      expect(stored!.completedCount, 2);
      expect(stored.currentIndex, 2);
    });

    test('reintenta después de un error de red', () async {
      var gets = 0;
      final repo = LocalLessonProgressRepository(MemoryLessonProgressStore());
      await repo.save(
        _local(currentIndex: 1, completed: {'s1'}, updatedAt: late),
      );
      final sync = LearningProgressSyncService(
        api: _service(
          MockClient((request) async {
            if (request.method == 'GET') {
              gets += 1;
              if (gets == 1) throw Exception('socket');
              return _json({
                'progress': _progressJson(status: 'NOT_STARTED', currentStep: 0),
              });
            }
            if (request.url.path.endsWith('/start')) {
              return _json({'progress': _progressJson()});
            }
            if (request.method == 'PUT') {
              return _json({
                'progress': _progressJson(currentStep: 2, completedSteps: 1),
              });
            }
            return _json({'message': 'no'}, 404);
          }),
        ),
        local: repo,
      );
      final failed = await sync.syncLesson(
        ownerId: 'user:u1',
        lessonId: 'l1',
        totalSteps: 5,
      );
      expect(failed.failed, isTrue);
      final retried = await sync.syncLesson(
        ownerId: 'user:u1',
        lessonId: 'l1',
        totalSteps: 5,
      );
      expect(retried.failed, isFalse);
      expect(retried.uploaded, isTrue);
      expect(retried.progress.syncStatus, ProgressSyncStatus.synced);
    });

    test('sincronizar dos veces no duplica filas', () async {
      var starts = 0;
      const progressId = 'same-row';
      final repo = LocalLessonProgressRepository(MemoryLessonProgressStore());
      await repo.save(
        _local(currentIndex: 1, completed: {'s1'}, updatedAt: late),
      );
      final sync = LearningProgressSyncService(
        api: _service(
          MockClient((request) async {
            if (request.method == 'GET') {
              return _json({
                'progress': starts == 0
                    ? _progressJson(status: 'NOT_STARTED', currentStep: 0)
                    : _progressJson(
                        id: progressId,
                        currentStep: 2,
                        completedSteps: 1,
                        updatedAt: late.add(const Duration(seconds: 1)).toIso8601String(),
                      ),
              });
            }
            if (request.url.path.endsWith('/start')) {
              starts += 1;
              return _json({'progress': _progressJson(id: progressId)});
            }
            if (request.method == 'PUT') {
              return _json({
                'progress': _progressJson(
                  id: progressId,
                  currentStep: 2,
                  completedSteps: 1,
                ),
              });
            }
            return _json({'message': 'no'}, 404);
          }),
        ),
        local: repo,
      );
      final first = await sync.syncLesson(
        ownerId: 'user:u1',
        lessonId: 'l1',
        totalSteps: 5,
      );
      final second = await sync.syncLesson(
        ownerId: 'user:u1',
        lessonId: 'l1',
        totalSteps: 5,
      );
      expect(first.uploaded, isTrue);
      expect(second.failed, isFalse);
      expect(starts, 1);
    });

    test('múltiples lecciones sincronizan por separado', () async {
      final paths = <String>[];
      final repo = LocalLessonProgressRepository(MemoryLessonProgressStore());
      await repo.save(
        _local(lessonId: 'l1', completed: {'s1'}, updatedAt: late),
      );
      await repo.save(
        _local(lessonId: 'l2', completed: {'a1', 'a2'}, updatedAt: late),
      );
      final sync = LearningProgressSyncService(
        api: _service(
          MockClient((request) async {
            paths.add('${request.method} ${request.url.path}');
            if (request.method == 'GET') {
              return _json({
                'progress': _progressJson(
                  status: 'NOT_STARTED',
                  lessonId: request.url.path.contains('l2') ? 'l2' : 'l1',
                  currentStep: 0,
                ),
              });
            }
            if (request.url.path.endsWith('/start')) {
              return _json({'progress': _progressJson()});
            }
            if (request.method == 'PUT') {
              return _json({'progress': _progressJson(completedSteps: 1)});
            }
            return _json({'message': 'no'}, 404);
          }),
        ),
        local: repo,
      );
      await sync.syncLesson(ownerId: 'user:u1', lessonId: 'l1', totalSteps: 5);
      await sync.syncLesson(ownerId: 'user:u1', lessonId: 'l2', totalSteps: 4);
      expect(paths, contains('GET /api/learning/lessons/l1/progress'));
      expect(paths, contains('GET /api/learning/lessons/l2/progress'));
      expect(paths, contains('PUT /api/learning/lessons/l1/progress'));
      expect(paths, contains('PUT /api/learning/lessons/l2/progress'));
    });

    test('lección completada se marca en el servidor', () async {
      final paths = <String>[];
      final repo = LocalLessonProgressRepository(MemoryLessonProgressStore());
      await repo.save(
        _local(
          currentIndex: 1,
          completed: {'s1', 's2'},
          total: 2,
          updatedAt: late,
        ),
      );
      final sync = LearningProgressSyncService(
        api: _service(
          MockClient((request) async {
            paths.add('${request.method} ${request.url.path}');
            if (request.method == 'GET') {
              return _json({
                'progress': _progressJson(status: 'NOT_STARTED', currentStep: 0),
              });
            }
            if (request.url.path.endsWith('/start')) {
              return _json({'progress': _progressJson()});
            }
            if (request.method == 'PUT') {
              return _json({
                'progress': _progressJson(
                  status: 'IN_PROGRESS',
                  currentStep: 2,
                  completedSteps: 2,
                ),
              });
            }
            if (request.url.path.endsWith('/complete')) {
              return _json({
                'progress': _progressJson(status: 'COMPLETED', completedSteps: 2),
              });
            }
            return _json({'message': 'no'}, 404);
          }),
        ),
        local: repo,
      );
      final result = await sync.syncLesson(
        ownerId: 'user:u1',
        lessonId: 'l1',
        totalSteps: 2,
      );
      expect(result.progress.isCompleted, isTrue);
      expect(paths, contains('POST /api/learning/lessons/l1/complete'));
    });
  });

  group('LearningController sync', () {
    test('usuario autenticado sincroniza al guardar local', () async {
      final paths = <String>[];
      final api = ApiClient(
        client: MockClient((request) async {
          paths.add('${request.method} ${request.url.path}');
          if (request.method == 'GET') {
            return _json({
              'progress': _progressJson(status: 'NOT_STARTED', currentStep: 0),
            });
          }
          if (request.url.path.endsWith('/start')) {
            return _json({'progress': _progressJson()});
          }
          if (request.method == 'PUT') {
            return _json({
              'progress': _progressJson(currentStep: 2, completedSteps: 1),
            });
          }
          return _json({'message': 'no'}, 404);
        }),
        baseUrl: 'http://localhost:3001',
      )..authToken = 'token';
      final auth = AuthController(
        service: AuthService(client: api, tokenStore: MemoryTokenStore()),
        restoreOnStart: false,
        initialStatus: AuthStatus.authenticated,
      );
      addTearDown(auth.dispose);
      final repo = LocalLessonProgressRepository(MemoryLessonProgressStore());
      final learning = LearningController(
        service: LearningService(api),
        auth: auth,
        localProgress: repo,
      );
      addTearDown(learning.dispose);
      await learning.saveLocalProgress(
        _local(
          ownerId: learning.progressOwnerId,
          currentIndex: 1,
          completed: {'s1'},
          updatedAt: late,
        ),
      );
      await learning.syncLessonProgress('l1', totalSteps: 5);
      expect(paths, contains('PUT /api/learning/lessons/l1/progress'));
      final stored = await repo.load(
        ownerId: learning.progressOwnerId,
        lessonId: 'l1',
      );
      expect(stored, isNotNull);
    });

    test('login no fusiona el progreso de invitado', () async {
      final store = MemoryLessonProgressStore();
      final repo = LocalLessonProgressRepository(store);
      await repo.save(
        _local(
          ownerId: LessonProgress.guestOwner,
          completed: {'guest-step'},
          updatedAt: late,
        ),
      );
      final api = ApiClient(
        client: MockClient((request) async {
          if (request.url.path == '/api/auth/login') {
            return _json({
              'accessToken': 'tok',
              'user': {
                'id': 'u1',
                'email': 'ana@example.com',
                'displayName': 'Ana',
              },
            });
          }
          if (request.url.path == '/api/learning/lessons') {
            return _json({'lessons': <Object>[]});
          }
          if (request.url.path == '/api/learning/progress') {
            return _json({'progress': <Object>[]});
          }
          return _json({
            'progress': _progressJson(status: 'NOT_STARTED', currentStep: 0),
          });
        }),
        baseUrl: 'http://localhost:3001',
      );
      final auth = AuthController(
        service: AuthService(client: api, tokenStore: MemoryTokenStore()),
        restoreOnStart: false,
        initialStatus: AuthStatus.guest,
      );
      addTearDown(auth.dispose);
      final learning = LearningController(
        service: LearningService(api),
        auth: auth,
        localProgress: repo,
      );
      addTearDown(learning.dispose);
      final logged = await auth.login(
        email: 'ana@example.com',
        password: 'secreto12',
      );
      expect(logged, isTrue);
      await Future<void>.delayed(Duration.zero);
      final guest = await repo.load(
        ownerId: LessonProgress.guestOwner,
        lessonId: 'l1',
      );
      final user = await repo.load(ownerId: 'user:u1', lessonId: 'l1');
      expect(guest!.completedStepIds, contains('guest-step'));
      expect(user, isNull);
    });

    test('logout no borra el progreso local del usuario', () async {
      final repo = LocalLessonProgressRepository(MemoryLessonProgressStore());
      await repo.save(
        _local(ownerId: 'user:u1', completed: {'s1'}, updatedAt: late),
      );
      final api = ApiClient(
        client: MockClient((request) async {
          return _json({'progress': <Object>[]});
        }),
        baseUrl: 'http://localhost:3001',
      )..authToken = 'token';
      final auth = AuthController(
        service: AuthService(client: api, tokenStore: MemoryTokenStore()),
        restoreOnStart: false,
        initialStatus: AuthStatus.authenticated,
      );
      addTearDown(auth.dispose);
      final learning = LearningController(
        service: LearningService(api),
        auth: auth,
        localProgress: repo,
      );
      addTearDown(learning.dispose);
      await auth.logout();
      await Future<void>.delayed(Duration.zero);
      final kept = await repo.load(ownerId: 'user:u1', lessonId: 'l1');
      expect(kept!.completedCount, 1);
      expect(learning.progressOwnerId, LessonProgress.guestOwner);
    });
  });
}
