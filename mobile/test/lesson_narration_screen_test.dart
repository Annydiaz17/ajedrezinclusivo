import 'dart:convert';

import 'package:ajedrez_inclusivo/core/accessibility/accessibility_controller.dart';
import 'package:ajedrez_inclusivo/core/accessibility/accessibility_scope.dart';
import 'package:ajedrez_inclusivo/core/accessibility/accessibility_settings.dart';
import 'package:ajedrez_inclusivo/core/network/api_client.dart';
import 'package:ajedrez_inclusivo/core/theme/app_theme.dart';
import 'package:ajedrez_inclusivo/core/theme/app_tokens.dart';
import 'package:ajedrez_inclusivo/features/auth/auth_scope.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_controller.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_service.dart';
import 'package:ajedrez_inclusivo/features/auth/services/memory_token_store.dart';
import 'package:ajedrez_inclusivo/features/learning/learning_messages.dart';
import 'package:ajedrez_inclusivo/features/learning/learning_scope.dart';
import 'package:ajedrez_inclusivo/features/learning/lesson_screen.dart';
import 'package:ajedrez_inclusivo/features/learning/services/learning_controller.dart';
import 'package:ajedrez_inclusivo/features/learning/services/learning_service.dart';
import 'package:ajedrez_inclusivo/features/voice/services/fake_speech_output_service.dart';
import 'package:ajedrez_inclusivo/features/voice/services/speech_output_service.dart';
import 'package:ajedrez_inclusivo/shared/widgets/accessible_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _iso = '2026-08-20T12:00:00.000Z';
const _startFen =
    'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

Map<String, dynamic> _stepJson({
  required String id,
  required int order,
  required String type,
  required String title,
  required String content,
  String instruction = '',
  String? fen,
}) {
  return {
    'id': id,
    'lessonId': 'l1',
    'order': order,
    'type': type,
    'title': title,
    'instruction': instruction,
    'content': content,
    'positionFen': fen,
    'expectedFrom': null,
    'expectedTo': null,
    'explanation': null,
    'createdAt': _iso,
    'updatedAt': _iso,
  };
}

Map<String, dynamic> _lessonJson({List<Map<String, dynamic>>? steps}) {
  return {
    'id': 'l1',
    'slug': 'movimiento-del-caballo',
    'title': 'Movimiento del caballo',
    'description': 'Cómo se mueve el caballo.',
    'level': 'BEGINNER',
    'order': 1,
    'estimatedMinutes': 10,
    'isPublished': true,
    'createdAt': _iso,
    'updatedAt': _iso,
    'steps': steps ??
        [
          _stepJson(
            id: 's1',
            order: 1,
            type: 'TEXT',
            title: '¿Cómo se mueve el caballo?',
            content:
                'El caballo se mueve formando una L. Puede avanzar dos casillas en una dirección y una hacia un lado.',
          ),
          _stepJson(
            id: 's2',
            order: 2,
            type: 'POSITION',
            title: 'Posición inicial',
            content: 'Observa el caballo de g1.',
            fen: _startFen,
          ),
        ],
  };
}

http.Response _json(Object body, [int status = 200]) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );
}

class _ThrowingOutput extends FakeSpeechOutputService {
  @override
  Future<void> engineSpeak(String text, SpeechPriority priority) {
    throw StateError('tts');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  AuthController authFor(
    ApiClient api, {
    AuthStatus status = AuthStatus.guest,
  }) {
    if (status == AuthStatus.authenticated) {
      api.authToken = 'token';
    }
    final auth = AuthController(
      service: AuthService(client: api, tokenStore: MemoryTokenStore()),
      restoreOnStart: false,
      initialStatus: status,
    );
    addTearDown(auth.dispose);
    return auth;
  }

  LearningController learningFor(ApiClient api, AuthController auth) {
    final learning = LearningController(
      service: LearningService(api),
      auth: auth,
    );
    addTearDown(learning.dispose);
    return learning;
  }

  Future<int> pumpLesson(
    WidgetTester tester, {
    required ApiClient api,
    required FakeSpeechOutputService output,
    required List<String> paths,
    AuthStatus status = AuthStatus.guest,
    AccessibilityController? a11y,
    bool voiceEnabled = true,
  }) async {
    await tester.binding.setSurfaceSize(const Size(420, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final accessibility = a11y ??
        AccessibilityController(
          AccessibilitySettings(
            voiceEnabled: voiceEnabled,
            textScale: TextScaleOption.normal,
          ),
        );
    if (a11y == null) {
      addTearDown(accessibility.dispose);
    }

    final auth = authFor(api, status: status);
    final learning = learningFor(api, auth);

    await tester.pumpWidget(
      AccessibilityScope(
        controller: accessibility,
        child: AuthScope(
          controller: auth,
          child: LearningScope(
            controller: learning,
            child: MaterialApp(
              theme: AppTheme.fromSettings(accessibility.settings),
              builder: (context, child) {
                final media = MediaQuery.of(context);
                return MediaQuery(
                  data: media.copyWith(
                    textScaler: TextScaler.linear(
                      accessibility.settings.textScale.factor,
                    ),
                  ),
                  child: child ?? const SizedBox.shrink(),
                );
              },
              home: LessonScreen(
                lessonId: 'l1',
                speechOutput: output,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return paths.length;
  }

  ApiClient apiTracking(List<String> paths, {Map<String, dynamic>? lesson}) {
    return ApiClient(
      client: MockClient((request) async {
        paths.add('${request.method} ${request.url.path}');
        if (request.url.path == '/api/learning/lessons/l1') {
          return _json({'lesson': lesson ?? _lessonJson()});
        }
        if (request.url.path == '/api/learning/progress') {
          return _json({'progress': <Object>[]});
        }
        if (request.url.path.endsWith('/start')) {
          return _json({
            'progress': {
              'id': 'p1',
              'lessonId': 'l1',
              'status': 'IN_PROGRESS',
              'currentStep': 1,
              'completedSteps': 0,
              'correctExercises': 0,
              'incorrectExercises': 0,
              'startedAt': _iso,
              'completedAt': null,
              'updatedAt': _iso,
            },
          });
        }
        return _json({'message': 'no'}, 404);
      }),
      baseUrl: 'http://localhost:3001',
    );
  }

  testWidgets('muestra Escuchar paso y no habla al abrir', (tester) async {
    final paths = <String>[];
    final output = FakeSpeechOutputService();
    addTearDown(output.dispose);
    await pumpLesson(
      tester,
      api: apiTracking(paths),
      output: output,
      paths: paths,
    );
    expect(find.text(LearningMessages.listenStepLabel), findsOneWidget);
    expect(output.spoken, isEmpty);
    final button = tester.widget<AccessibleButton>(
      find.widgetWithText(
        AccessibleButton,
        LearningMessages.listenStepLabel,
      ),
    );
    expect(button.semanticLabel, LearningMessages.listenStepSemantics);
  });

  testWidgets('pulsar Escuchar paso inicia TTS', (tester) async {
    final paths = <String>[];
    final output = FakeSpeechOutputService();
    addTearDown(output.dispose);
    final before = await pumpLesson(
      tester,
      api: apiTracking(paths),
      output: output,
      paths: paths,
    );
    await tester.ensureVisible(find.text(LearningMessages.listenStepLabel));
    await tester.tap(find.text(LearningMessages.listenStepLabel));
    await tester.pumpAndSettle();

    expect(output.spoken, isNotEmpty);
    expect(output.spoken.single, contains('Movimiento del caballo'));
    expect(output.spoken.single, contains('Paso 1'));
    expect(output.spoken.single, contains('¿Cómo se mueve el caballo?'));
    expect(output.spoken.single, contains('El caballo se mueve formando una L'));
    expect(output.spoken.single, isNot(contains(_startFen)));
    expect(paths.length, before);
    expect(paths.any((path) => path.contains('/api/ai')), isFalse);
  });

  testWidgets('Detener narración cancela el TTS', (tester) async {
    final paths = <String>[];
    final output = FakeSpeechOutputService()..holdSpeech = true;
    addTearDown(output.dispose);
    await pumpLesson(
      tester,
      api: apiTracking(paths),
      output: output,
      paths: paths,
    );
    await tester.tap(find.text(LearningMessages.listenStepLabel));
    await tester.pump();
    expect(find.text(LearningMessages.stopNarrationLabel), findsOneWidget);
    expect(find.text(LearningMessages.narrationPlaying), findsOneWidget);

    await tester.tap(find.text(LearningMessages.stopNarrationLabel));
    await tester.pumpAndSettle();
    expect(output.stopCount, greaterThan(0));
    expect(find.text(LearningMessages.listenStepLabel), findsOneWidget);
    expect(find.text(LearningMessages.narrationStopped), findsOneWidget);
  });

  testWidgets('voiceEnabled false no inicia TTS', (tester) async {
    final paths = <String>[];
    final output = FakeSpeechOutputService();
    addTearDown(output.dispose);
    await pumpLesson(
      tester,
      api: apiTracking(paths),
      output: output,
      paths: paths,
      voiceEnabled: false,
    );
    await tester.tap(find.text(LearningMessages.listenStepLabel));
    await tester.pumpAndSettle();
    expect(output.spoken, isEmpty);
    expect(find.text(LearningMessages.voiceDisabled), findsOneWidget);
    expect(find.text('Movimiento del caballo'), findsWidgets);
  });

  testWidgets('cambiar de paso detiene la narración activa', (tester) async {
    final paths = <String>[];
    final output = FakeSpeechOutputService()..holdSpeech = true;
    addTearDown(output.dispose);
    await pumpLesson(
      tester,
      api: apiTracking(paths),
      output: output,
      paths: paths,
    );
    await tester.tap(find.text(LearningMessages.listenStepLabel));
    await tester.pump();
    expect(find.text(LearningMessages.stopNarrationLabel), findsOneWidget);

    await tester.ensureVisible(find.text(LearningMessages.next));
    await tester.tap(find.text(LearningMessages.next));
    await tester.pumpAndSettle();

    expect(output.stopCount, greaterThan(0));
    expect(find.text(LearningMessages.listenStepLabel), findsOneWidget);
    expect(find.text('Paso 2 de 4'), findsOneWidget);
    expect(output.spoken, isEmpty);
  });

  testWidgets('el FEN no se envía al TTS', (tester) async {
    final paths = <String>[];
    final output = FakeSpeechOutputService();
    addTearDown(output.dispose);
    await pumpLesson(
      tester,
      api: apiTracking(paths),
      output: output,
      paths: paths,
    );
    await tester.ensureVisible(find.text(LearningMessages.next));
    await tester.tap(find.text(LearningMessages.next));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(LearningMessages.listenStepLabel));
    await tester.tap(find.text(LearningMessages.listenStepLabel));
    await tester.pumpAndSettle();

    expect(output.spoken, isNotEmpty);
    expect(output.spoken.single, isNot(contains(_startFen)));
    expect(output.spoken.single, isNot(contains('rnbqkbnr')));
    expect(output.spoken.single, contains('En el tablero puedes ver'));
  });

  testWidgets('error del TTS no rompe la lección', (tester) async {
    final paths = <String>[];
    final output = _ThrowingOutput();
    addTearDown(output.dispose);
    await pumpLesson(
      tester,
      api: apiTracking(paths),
      output: output,
      paths: paths,
    );
    await tester.tap(find.text(LearningMessages.listenStepLabel));
    await tester.pumpAndSettle();
    expect(find.text(LearningMessages.narrationFailed), findsOneWidget);
    expect(find.text('Movimiento del caballo'), findsWidgets);
    expect(find.text(LearningMessages.listenStepLabel), findsOneWidget);
  });

  testWidgets('invitado puede narrar sin llamadas extra', (tester) async {
    final paths = <String>[];
    final output = FakeSpeechOutputService();
    addTearDown(output.dispose);
    final before = await pumpLesson(
      tester,
      api: apiTracking(paths),
      output: output,
      paths: paths,
    );
    await tester.tap(find.text(LearningMessages.listenStepLabel));
    await tester.pumpAndSettle();
    expect(output.spoken, isNotEmpty);
    expect(paths.length, before);
    expect(paths.any((path) => path.contains('/start')), isFalse);
    expect(paths.any((path) => path.contains('/api/ai')), isFalse);
  });

  testWidgets('usuario autenticado puede narrar sin Gemini', (tester) async {
    final paths = <String>[];
    final output = FakeSpeechOutputService();
    addTearDown(output.dispose);
    final before = await pumpLesson(
      tester,
      api: apiTracking(paths),
      output: output,
      paths: paths,
      status: AuthStatus.authenticated,
    );
    await tester.tap(find.text(LearningMessages.listenStepLabel));
    await tester.pumpAndSettle();
    expect(output.spoken, isNotEmpty);
    expect(paths.length, before);
    expect(paths.any((path) => path.contains('/api/ai')), isFalse);
  });

  testWidgets('alto contraste y texto grande mantienen el botón', (tester) async {
    final paths = <String>[];
    final output = FakeSpeechOutputService();
    addTearDown(output.dispose);
    final a11y = AccessibilityController(
      const AccessibilitySettings(
        voiceEnabled: true,
        contrast: ContrastMode.high,
        textScale: TextScaleOption.veryLarge,
      ),
    );
    addTearDown(a11y.dispose);
    await pumpLesson(
      tester,
      api: apiTracking(paths),
      output: output,
      paths: paths,
      a11y: a11y,
    );
    final context = tester.element(find.byType(LessonScreen));
    expect(context.palette, AppPalette.highContrast);
    expect(MediaQuery.of(context).textScaler.scale(10), closeTo(14.5, 0.01));
    expect(find.text(LearningMessages.listenStepLabel), findsOneWidget);
  });
}
