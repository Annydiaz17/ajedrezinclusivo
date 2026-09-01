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
import 'package:ajedrez_inclusivo/features/chess/chess_board.dart';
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
const _fen =
    'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

Map<String, dynamic> _stepJson({
  required String id,
  required int order,
  required String type,
  required String title,
  required String content,
  String instruction = 'Elige una respuesta.',
  String? fen,
  String? expectedFrom,
  String? explanation,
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
    'expectedFrom': expectedFrom,
    'expectedTo': null,
    'explanation': explanation,
    'createdAt': _iso,
    'updatedAt': _iso,
  };
}

Map<String, dynamic> _lessonJson(List<Map<String, dynamic>> steps) {
  return {
    'id': 'l1',
    'slug': 'introduccion-al-ajedrez',
    'title': 'Introducción al ajedrez',
    'description': 'Practica con ejercicios.',
    'level': 'BEGINNER',
    'order': 1,
    'estimatedMinutes': 5,
    'isPublished': true,
    'createdAt': _iso,
    'updatedAt': _iso,
    'steps': steps,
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

  final mcStep = _stepJson(
    id: 'local-mc-knight',
    order: 1,
    type: 'QUIZ',
    title: 'Pregunta',
    content: '¿Qué pieza se mueve en forma de L?',
  );
  final textStep = _stepJson(
    id: 's-text',
    order: 2,
    type: 'TEXT',
    title: 'Siguiente contenido',
    content: 'Puedes seguir leyendo.',
  );
  final positionStep = _stepJson(
    id: 's-pos',
    order: 1,
    type: 'EXERCISE',
    title: 'Posición',
    content: 'Observa g1.',
    fen: _fen,
    expectedFrom: 'g1',
    explanation: 'En g1 hay un caballo blanco.',
  );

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

  ApiClient apiTracking(List<String> paths, Map<String, dynamic> lesson) {
    return ApiClient(
      client: MockClient((request) async {
        paths.add('${request.method} ${request.url.path}');
        if (request.url.path == '/api/learning/lessons/l1') {
          return _json({'lesson': lesson});
        }
        return _json({'message': 'no'}, 404);
      }),
      baseUrl: 'http://localhost:3001',
    );
  }

  Future<int> pumpLesson(
    WidgetTester tester, {
    required List<String> paths,
    required Map<String, dynamic> lesson,
    required FakeSpeechOutputService output,
    AuthStatus status = AuthStatus.guest,
    AccessibilityController? a11y,
    bool voiceEnabled = true,
  }) async {
    await tester.binding.setSurfaceSize(const Size(420, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final accessibility = a11y ??
        AccessibilityController(
          AccessibilitySettings(voiceEnabled: voiceEnabled),
        );
    if (a11y == null) addTearDown(accessibility.dispose);
    final api = apiTracking(paths, lesson);
    final auth = authFor(api, status: status);
    final learning = LearningController(
      service: LearningService(api),
      auth: auth,
    );
    addTearDown(learning.dispose);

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
              home: LessonScreen(lessonId: 'l1', speechOutput: output),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return paths.length;
  }

  testWidgets('pregunta, opciones, respuesta correcta y Continuar', (tester) async {
    final paths = <String>[];
    final output = FakeSpeechOutputService();
    addTearDown(output.dispose);
    await pumpLesson(
      tester,
      paths: paths,
      lesson: _lessonJson([mcStep, textStep]),
      output: output,
    );

    expect(find.text('¿Qué pieza se mueve en forma de L?'), findsOneWidget);
    expect(find.text('Peón'), findsOneWidget);
    expect(find.text('Caballo'), findsOneWidget);
    expect(find.text('Alfil'), findsOneWidget);
    expect(find.text('Torre'), findsOneWidget);
    expect(find.text(LearningMessages.exerciseSubmit), findsOneWidget);
    expect(find.text(LearningMessages.exerciseContinue), findsNothing);
    expect(find.text(LearningMessages.next), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp(LearningMessages.exerciseQuestionSemantics)),
      findsWidgets,
    );

    final option = tester.widget<AccessibleButton>(
      find.widgetWithText(AccessibleButton, 'Caballo'),
    );
    expect(option.semanticLabel, 'Opción Caballo');

    await tester.ensureVisible(find.text('Caballo'));
    await tester.tap(find.text('Caballo'));
    await tester.pump();
    await tester.ensureVisible(find.text(LearningMessages.exerciseSubmit));
    await tester.tap(find.text(LearningMessages.exerciseSubmit));
    await tester.pumpAndSettle();

    expect(find.text(LearningMessages.exerciseCorrect), findsOneWidget);
    expect(
      find.textContaining('dos casillas en una dirección'),
      findsOneWidget,
    );
    expect(find.text(LearningMessages.exerciseContinue), findsOneWidget);
    expect(find.text(LearningMessages.next), findsNothing);
    expect(find.text('Siguiente contenido'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('Respuesta correcta')), findsWidgets);
    expect(
      find.bySemanticsLabel(LearningMessages.exerciseContinueSemantics),
      findsOneWidget,
    );

    await tester.tap(find.text(LearningMessages.exerciseContinue));
    await tester.pumpAndSettle();
    expect(find.text('Siguiente contenido'), findsOneWidget);
  });

  testWidgets('feedback incorrecto no avanza solo', (tester) async {
    final paths = <String>[];
    final output = FakeSpeechOutputService();
    addTearDown(output.dispose);
    await pumpLesson(
      tester,
      paths: paths,
      lesson: _lessonJson([mcStep, textStep]),
      output: output,
    );
    await tester.tap(find.text('Peón'));
    await tester.pump();
    await tester.tap(find.text(LearningMessages.exerciseSubmit));
    await tester.pumpAndSettle();
    expect(find.text(LearningMessages.exerciseIncorrect), findsOneWidget);
    expect(find.textContaining('La respuesta correcta es Caballo'), findsOneWidget);
    expect(find.text('¿Qué pieza se mueve en forma de L?'), findsOneWidget);
    expect(find.text('Siguiente contenido'), findsNothing);
    expect(find.text(LearningMessages.next), findsNothing);
    expect(find.text(LearningMessages.exerciseContinue), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Respuesta incorrecta')), findsWidgets);
  });

  testWidgets('verdadero o falso evalúa en local', (tester) async {
    final paths = <String>[];
    final output = FakeSpeechOutputService();
    addTearDown(output.dispose);
    final tfStep = _stepJson(
      id: 'local-tf-intro',
      order: 1,
      type: 'QUIZ',
      title: 'Verdadero o falso',
      content: 'El alfil puede moverse únicamente en línea recta.',
    );
    await pumpLesson(
      tester,
      paths: paths,
      lesson: _lessonJson([tfStep]),
      output: output,
    );
    expect(find.text('Verdadero'), findsOneWidget);
    expect(find.text('Falso'), findsOneWidget);
    await tester.tap(find.text('Falso'));
    await tester.pump();
    await tester.tap(find.text(LearningMessages.exerciseSubmit));
    await tester.pumpAndSettle();
    expect(find.text(LearningMessages.exerciseCorrect), findsOneWidget);
    expect(find.text(LearningMessages.exerciseContinue), findsOneWidget);
  });

  testWidgets('narración manual, detener y voiceEnabled false', (tester) async {
    final paths = <String>[];
    final output = FakeSpeechOutputService()..holdSpeech = true;
    addTearDown(output.dispose);
    await pumpLesson(
      tester,
      paths: paths,
      lesson: _lessonJson([mcStep]),
      output: output,
    );
    await tester.ensureVisible(find.text(LearningMessages.listenExerciseLabel));
    await tester.tap(find.text(LearningMessages.listenExerciseLabel));
    await tester.pump();
    expect(find.text(LearningMessages.stopNarrationLabel), findsOneWidget);
    await tester.tap(find.text(LearningMessages.stopNarrationLabel));
    await tester.pumpAndSettle();
    expect(output.stopCount, greaterThan(0));

    final silent = FakeSpeechOutputService();
    addTearDown(silent.dispose);
    final silentPaths = <String>[];
    await tester.pumpWidget(const SizedBox.shrink());
    await pumpLesson(
      tester,
      paths: silentPaths,
      lesson: _lessonJson([mcStep]),
      output: silent,
      voiceEnabled: false,
    );
    await tester.tap(find.text(LearningMessages.listenExerciseLabel));
    await tester.pumpAndSettle();
    expect(silent.spoken, isEmpty);
    expect(find.text(LearningMessages.voiceDisabled), findsOneWidget);
  });

  testWidgets('Escuchar ejercicio envía pregunta y opciones, no FEN', (tester) async {
    final paths = <String>[];
    final output = FakeSpeechOutputService();
    addTearDown(output.dispose);
    await pumpLesson(
      tester,
      paths: paths,
      lesson: _lessonJson([mcStep]),
      output: output,
    );
    await tester.tap(find.text(LearningMessages.listenExerciseLabel));
    await tester.pumpAndSettle();
    expect(output.spoken, isNotEmpty);
    expect(output.spoken.single, contains('Ejercicio'));
    expect(output.spoken.single, contains('¿Qué pieza se mueve en forma de L?'));
    expect(output.spoken.single, contains('Caballo'));
    expect(output.spoken.single, isNot(contains(_fen)));

    await tester.tap(find.text('Caballo'));
    await tester.pump();
    await tester.tap(find.text(LearningMessages.exerciseSubmit));
    await tester.pumpAndSettle();
    await tester.tap(find.text(LearningMessages.listenExerciseLabel));
    await tester.pumpAndSettle();
    expect(output.spoken.last, contains(LearningMessages.exerciseCorrect));
    expect(output.spoken.last, isNot(contains(_fen)));
  });

  testWidgets('error del TTS no rompe el ejercicio', (tester) async {
    final paths = <String>[];
    final output = _ThrowingOutput();
    addTearDown(output.dispose);
    await pumpLesson(
      tester,
      paths: paths,
      lesson: _lessonJson([mcStep]),
      output: output,
    );
    await tester.tap(find.text(LearningMessages.listenExerciseLabel));
    await tester.pumpAndSettle();
    expect(find.text(LearningMessages.narrationFailed), findsOneWidget);
    expect(find.text('¿Qué pieza se mueve en forma de L?'), findsOneWidget);
  });

  testWidgets('ejercicio con tablero no muestra el FEN', (tester) async {
    final paths = <String>[];
    final output = FakeSpeechOutputService();
    addTearDown(output.dispose);
    await pumpLesson(
      tester,
      paths: paths,
      lesson: _lessonJson([positionStep]),
      output: output,
    );
    expect(find.text('¿Qué pieza está en g1?'), findsOneWidget);
    expect(find.byType(ChessBoard), findsOneWidget);
    expect(find.textContaining('rnbqkbnr'), findsNothing);
    await tester.ensureVisible(find.text('Caballo'));
    await tester.tap(find.text('Caballo'));
    await tester.pump();
    await tester.ensureVisible(find.text(LearningMessages.exerciseSubmit));
    await tester.tap(find.text(LearningMessages.exerciseSubmit));
    await tester.pumpAndSettle();
    expect(find.text(LearningMessages.exerciseCorrect), findsOneWidget);
  });

  testWidgets('invitado y autenticado evalúan sin Gemini ni backend extra', (tester) async {
    for (final status in [AuthStatus.guest, AuthStatus.authenticated]) {
      final paths = <String>[];
      final output = FakeSpeechOutputService();
      addTearDown(output.dispose);
      final before = await pumpLesson(
        tester,
        paths: paths,
        lesson: _lessonJson([mcStep]),
        output: output,
        status: status,
      );
      await tester.tap(find.text('Caballo'));
      await tester.pump();
      await tester.tap(find.text(LearningMessages.exerciseSubmit));
      await tester.pumpAndSettle();
      expect(find.text(LearningMessages.exerciseCorrect), findsOneWidget);
      expect(paths.length, before);
      expect(paths.any((path) => path.contains('/api/ai')), isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('alto contraste y texto grande', (tester) async {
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
      paths: paths,
      lesson: _lessonJson([mcStep]),
      output: output,
      a11y: a11y,
    );
    final context = tester.element(find.byType(LessonScreen));
    expect(context.palette, AppPalette.highContrast);
    expect(MediaQuery.of(context).textScaler.scale(10), closeTo(14.5, 0.01));
    expect(find.text('¿Qué pieza se mueve en forma de L?'), findsOneWidget);
  });
}
