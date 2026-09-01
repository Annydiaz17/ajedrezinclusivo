import 'package:ajedrez_inclusivo/features/auth/services/auth_controller.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_service.dart';
import 'package:ajedrez_inclusivo/features/auth/services/memory_token_store.dart';
import 'package:ajedrez_inclusivo/features/learning/models/learning_enums.dart';
import 'package:ajedrez_inclusivo/features/learning/progress/lesson_progress.dart';
import 'package:ajedrez_inclusivo/features/learning/progress/lesson_progress_repository.dart';
import 'package:ajedrez_inclusivo/features/learning/progress/lesson_progress_store.dart';
import 'package:ajedrez_inclusivo/core/network/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final now = DateTime.utc(2026, 8, 31, 12);

  LessonProgress empty({
    String lessonId = 'l1',
    String ownerId = LessonProgress.guestOwner,
    int total = 5,
  }) {
    return LessonProgress.empty(
      lessonId: lessonId,
      ownerId: ownerId,
      totalSteps: total,
    );
  }

  test('progreso inicial', () {
    final progress = empty();
    expect(progress.status, LessonProgressStatus.notStarted);
    expect(progress.completedCount, 0);
    expect(progress.percent, 0);
    expect(progress.isCompleted, isFalse);
    expect(progress.currentIndex, 0);
  });

  test('completar paso y calcular porcentaje', () {
    final progress = empty().markStepCompleted(
      's1',
      currentIndex: 1,
      now: now,
    );
    expect(progress.status, LessonProgressStatus.inProgress);
    expect(progress.completedCount, 1);
    expect(progress.percent, 20);
    expect(progress.completedStepIds, contains('s1'));
    expect(progress.currentIndex, 1);
  });

  test('completar todos los pasos', () {
    var progress = empty(total: 2);
    progress = progress.markStepCompleted('s1', currentIndex: 1, now: now);
    progress = progress.markStepCompleted('s2', currentIndex: 1, now: now);
    expect(progress.isCompleted, isTrue);
    expect(progress.percent, 100);
    expect(progress.status, LessonProgressStatus.completed);
  });

  test('lección inexistente', () async {
    final repo = LocalLessonProgressRepository(MemoryLessonProgressStore());
    expect(
      await repo.load(ownerId: LessonProgress.guestOwner, lessonId: 'no-existe'),
      isNull,
    );
    expect(await repo.load(ownerId: LessonProgress.guestOwner, lessonId: ''), isNull);
  });

  test('guardar y recuperar progreso parcial', () async {
    final store = MemoryLessonProgressStore();
    final repo = LocalLessonProgressRepository(store);
    final saved = empty().markStepCompleted('s1', currentIndex: 1, now: now);
    await repo.save(saved);
    final loaded = await repo.load(
      ownerId: LessonProgress.guestOwner,
      lessonId: 'l1',
    );
    expect(loaded, isNotNull);
    expect(loaded!.completedCount, 1);
    expect(loaded.percent, 20);
    expect(loaded.currentIndex, 1);
    expect(loaded.isCompleted, isFalse);
  });

  test('guardar y recuperar progreso completo', () async {
    final repo = LocalLessonProgressRepository(MemoryLessonProgressStore());
    var progress = empty(total: 1).markStepCompleted(
      's1',
      currentIndex: 0,
      now: now,
    );
    await repo.save(progress);
    final loaded = await repo.load(
      ownerId: LessonProgress.guestOwner,
      lessonId: 'l1',
    );
    expect(loaded!.isCompleted, isTrue);
    expect(loaded.percent, 100);
  });

  test('persistencia después de recrear el repositorio', () async {
    final shared = <String, String>{};
    final first = LocalLessonProgressRepository(MemoryLessonProgressStore(shared));
    await first.save(
      empty().markStepCompleted('s1', currentIndex: 2, now: now),
    );
    final second =
        LocalLessonProgressRepository(MemoryLessonProgressStore(shared));
    final loaded = await second.load(
      ownerId: LessonProgress.guestOwner,
      lessonId: 'l1',
    );
    expect(loaded!.currentIndex, 2);
    expect(loaded.completedStepIds, contains('s1'));
  });

  test('SharedPreferences conserva el progreso al recrear el repositorio', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final first = LocalLessonProgressRepository(
      SharedPreferencesLessonProgressStore(preferences: prefs),
    );
    await first.save(
      empty().markStepCompleted('s2', currentIndex: 1, now: now),
    );
    final second = LocalLessonProgressRepository(
      SharedPreferencesLessonProgressStore(preferences: prefs),
    );
    final loaded = await second.load(
      ownerId: LessonProgress.guestOwner,
      lessonId: 'l1',
    );
    expect(loaded!.completedStepIds, contains('s2'));
  });

  test('usuario invitado y autenticado no mezclan progreso', () async {
    final repo = LocalLessonProgressRepository(MemoryLessonProgressStore());
    await repo.save(
      empty(ownerId: LessonProgress.guestOwner).markStepCompleted(
        's1',
        currentIndex: 1,
        now: now,
      ),
    );
    await repo.save(
      empty(ownerId: 'user:abc').markStepCompleted(
        's1',
        currentIndex: 0,
        now: now,
      ).markStepCompleted('s2', currentIndex: 2, now: now),
    );
    final guest = await repo.load(
      ownerId: LessonProgress.guestOwner,
      lessonId: 'l1',
    );
    final user = await repo.load(ownerId: 'user:abc', lessonId: 'l1');
    expect(guest!.completedCount, 1);
    expect(user!.completedCount, 2);
    expect(user.currentIndex, 2);
  });

  test('ownerIdFor distingue invitado y sesión autenticada', () {
    final api = ApiClient(
      client: MockClient((request) async => throw StateError('red')),
      baseUrl: 'http://localhost:3001',
    );
    final guest = AuthController(
      service: AuthService(client: api, tokenStore: MemoryTokenStore()),
      restoreOnStart: false,
      initialStatus: AuthStatus.guest,
    );
    addTearDown(guest.dispose);
    final auth = AuthController(
      service: AuthService(client: api, tokenStore: MemoryTokenStore()),
      restoreOnStart: false,
      initialStatus: AuthStatus.authenticated,
    );
    addTearDown(auth.dispose);
    expect(LessonProgress.ownerIdFor(guest), LessonProgress.guestOwner);
    expect(LessonProgress.ownerIdFor(auth), 'user:session');
  });

  test('abandonar no borra el progreso guardado', () async {
    final repo = LocalLessonProgressRepository(MemoryLessonProgressStore());
    await repo.save(
      empty().markStepCompleted('s1', currentIndex: 2, now: now),
    );
    final afterLeave = await repo.load(
      ownerId: LessonProgress.guestOwner,
      lessonId: 'l1',
    );
    expect(afterLeave, isNotNull);
    expect(afterLeave!.currentIndex, 2);
    expect(afterLeave.completedCount, 1);
  });

  test('el porcentaje no se almacena, se deriva', () {
    final json = empty()
        .markStepCompleted('s1', currentIndex: 1, now: now)
        .toJson();
    expect(json.containsKey('percent'), isFalse);
    expect(json.containsKey('completed'), isFalse);
    expect(LessonProgress.fromJson(json).percent, 20);
  });
}
