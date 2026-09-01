import 'dart:async';
import 'dart:convert';

import 'package:ajedrez_inclusivo/app.dart';
import 'package:ajedrez_inclusivo/core/accessibility/accessibility_controller.dart';
import 'package:ajedrez_inclusivo/core/accessibility/accessibility_settings.dart';
import 'package:ajedrez_inclusivo/core/network/api_client.dart';
import 'package:ajedrez_inclusivo/core/theme/app_theme.dart';
import 'package:ajedrez_inclusivo/core/theme/app_tokens.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_controller.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_service.dart';
import 'package:ajedrez_inclusivo/features/auth/services/memory_token_store.dart';
import 'package:ajedrez_inclusivo/features/chess/chess_board.dart';
import 'package:ajedrez_inclusivo/features/learn/learn_screen.dart';
import 'package:ajedrez_inclusivo/features/learning/learning_messages.dart';
import 'package:ajedrez_inclusivo/features/learning/services/learning_controller.dart';
import 'package:ajedrez_inclusivo/features/learning/services/learning_service.dart';
import 'package:ajedrez_inclusivo/features/learning/widgets/lesson_card.dart';
import 'package:ajedrez_inclusivo/shared/widgets/accessible_button.dart';
import 'package:ajedrez_inclusivo/shared/widgets/accessible_card.dart';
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
  String instruction = 'Lee este paso.',
  String? fen,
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
    'expectedFrom': null,
    'expectedTo': null,
    'explanation': explanation,
    'createdAt': _iso,
    'updatedAt': _iso,
  };
}

Map<String, dynamic> _lessonJson({
  String id = 'l1',
  String slug = 'introduccion-al-ajedrez',
  String title = 'Introducción al ajedrez',
  String description = 'Aprende los conceptos básicos del juego.',
  int minutes = 5,
  int order = 1,
  List<Map<String, dynamic>>? steps,
}) {
  return {
    'id': id,
    'slug': slug,
    'title': title,
    'description': description,
    'level': 'BEGINNER',
    'order': order,
    'estimatedMinutes': minutes,
    'isPublished': true,
    'createdAt': _iso,
    'updatedAt': _iso,
    'steps': ?steps,
  };
}

List<Map<String, dynamic>> get _introSteps => [
      _stepJson(
        id: 's1',
        order: 1,
        type: 'TEXT',
        title: 'Qué es el ajedrez',
        content: 'El ajedrez es un juego de estrategia.',
      ),
      _stepJson(
        id: 's2',
        order: 2,
        type: 'EXPLANATION',
        title: 'El objetivo',
        content: 'Gana quien da jaque mate.',
        explanation: 'El jaque mate termina la partida.',
      ),
      _stepJson(
        id: 's3',
        order: 3,
        type: 'POSITION',
        title: 'Posición inicial',
        content: 'Observa el caballo de g1.',
        fen: _startFen,
      ),
      _stepJson(
        id: 's4',
        order: 4,
        type: 'EXERCISE',
        title: 'Mueve el caballo',
        content: 'Practica el salto.',
      ),
      _stepJson(
        id: 's5',
        order: 5,
        type: 'QUIZ',
        title: 'Pregunta de práctica',
        content: '¿Cómo se mueve el caballo?',
      ),
    ];

Map<String, dynamic> _progressJson({
  String status = 'IN_PROGRESS',
  int currentStep = 1,
  int completedSteps = 0,
}) {
  return {
    'id': 'p1',
    'lessonId': 'l1',
    'status': status,
    'currentStep': currentStep,
    'completedSteps': completedSteps,
    'correctExercises': 0,
    'incorrectExercises': 0,
    'startedAt': status == 'NOT_STARTED' ? null : _iso,
    'completedAt': status == 'COMPLETED' ? _iso : null,
    'updatedAt': status == 'NOT_STARTED' ? null : _iso,
  };
}

http.Response _json(Object body, [int status = 200]) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );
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

  Future<void> pumpApp(
    WidgetTester tester, {
    required AuthController auth,
    required LearningController learning,
    AccessibilityController? a11y,
  }) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      AjedrezInclusivoApp(
        controller: a11y,
        authController: auth,
        learningController: learning,
      ),
    );
    await tester.pump();
  }

  Future<void> openLearn(WidgetTester tester) async {
    await tester.tap(find.text('Aprender ajedrez'));
    await tester.pumpAndSettle();
  }

  Future<void> openIntroAsGuest(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Comenzar').first);
    await tester.tap(find.text('Comenzar').first);
    await tester.pumpAndSettle();
  }

  testWidgets('carga las lecciones remotas', (tester) async {
    final api = ApiClient(
      client: MockClient((request) async {
        expect(request.url.path, '/api/learning/lessons');
        return _json({
          'lessons': [
            _lessonJson(),
            _lessonJson(
              id: 'l2',
              slug: 'las-piezas',
              title: 'Las piezas del ajedrez',
              order: 2,
            ),
            _lessonJson(
              id: 'l3',
              slug: 'movimiento-del-caballo',
              title: 'El movimiento del caballo',
              order: 3,
            ),
          ],
        });
      }),
      baseUrl: 'http://localhost:3001',
    );
    final auth = authFor(api);
    await pumpApp(tester, auth: auth, learning: learningFor(api, auth));
    await openLearn(tester);

    expect(find.text(LearningMessages.catalogTitle), findsWidgets);
    expect(find.text(LearningMessages.catalogSubtitle), findsOneWidget);
    expect(find.text('Introducción al ajedrez'), findsOneWidget);
    expect(find.text('Las piezas del ajedrez'), findsOneWidget);
    expect(find.text('El movimiento del caballo'), findsOneWidget);
    expect(find.byType(LessonCard), findsNWidgets(3));
  });

  testWidgets('muestra loading al buscar lecciones', (tester) async {
    final catalog = Completer<http.Response>();
    final api = ApiClient(
      client: MockClient((request) => catalog.future),
      baseUrl: 'http://localhost:3001',
    );
    final auth = authFor(api);
    await pumpApp(tester, auth: auth, learning: learningFor(api, auth));
    await tester.tap(find.text('Aprender ajedrez'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text(LearningMessages.loadingLessons), findsOneWidget);
    catalog.complete(_json({'lessons': [_lessonJson()]}));
    await tester.pumpAndSettle();
    expect(find.text('Introducción al ajedrez'), findsOneWidget);
  });

  testWidgets('muestra error y permite reintentar', (tester) async {
    var fail = true;
    final api = ApiClient(
      client: MockClient((request) async {
        if (fail) {
          fail = false;
          throw Exception('socket');
        }
        return _json({'lessons': [_lessonJson()]});
      }),
      baseUrl: 'http://localhost:3001',
    );
    final auth = authFor(api);
    await pumpApp(tester, auth: auth, learning: learningFor(api, auth));
    await openLearn(tester);

    expect(find.text(LearningMessages.loadError), findsOneWidget);
    expect(find.text(LearningMessages.retry), findsOneWidget);
    await tester.tap(find.text(LearningMessages.retry));
    await tester.pumpAndSettle();
    expect(find.text('Introducción al ajedrez'), findsOneWidget);
  });

  testWidgets('muestra empty si no hay lecciones', (tester) async {
    final api = ApiClient(
      client: MockClient((request) async => _json({'lessons': <Object>[]})),
      baseUrl: 'http://localhost:3001',
    );
    final auth = authFor(api);
    await pumpApp(tester, auth: auth, learning: learningFor(api, auth));
    await openLearn(tester);
    expect(find.text(LearningMessages.emptyLessons), findsOneWidget);
  });

  testWidgets('LessonCard muestra datos y semántica', (tester) async {
    final api = ApiClient(
      client: MockClient((request) async {
        return _json({'lessons': [_lessonJson()]});
      }),
      baseUrl: 'http://localhost:3001',
    );
    final auth = authFor(api);
    await pumpApp(tester, auth: auth, learning: learningFor(api, auth));
    await openLearn(tester);

    expect(find.text('Introducción al ajedrez'), findsOneWidget);
    expect(find.text('Aprende los conceptos básicos del juego.'), findsOneWidget);
    expect(find.text('Nivel: Principiante'), findsOneWidget);
    expect(find.text('Duración aproximada: 5 minutos'), findsOneWidget);
    expect(find.text(LearningMessages.notStarted), findsOneWidget);
    expect(find.text(LearningMessages.start), findsOneWidget);
    expect(
      tester
          .widget<AccessibleCard>(find.byType(AccessibleCard).first)
          .semanticLabel,
      'Lección Introducción al ajedrez. Nivel Principiante. 5 minutos. Sin comenzar. Botón Comenzar.',
    );
  });

  testWidgets('navega al detalle, pasos y FEN visual', (tester) async {
    final paths = <String>[];
    final api = ApiClient(
      client: MockClient((request) async {
        paths.add('${request.method} ${request.url.path}');
        if (request.url.path == '/api/learning/lessons') {
          return _json({'lessons': [_lessonJson()]});
        }
        if (request.url.path == '/api/learning/lessons/l1') {
          return _json({
            'lesson': _lessonJson(steps: _introSteps),
          });
        }
        return _json({'message': 'no'}, 404);
      }),
      baseUrl: 'http://localhost:3001',
    );
    final auth = authFor(api);
    await pumpApp(tester, auth: auth, learning: learningFor(api, auth));
    await openLearn(tester);
    await openIntroAsGuest(tester);

    expect(find.text('Qué es el ajedrez'), findsWidgets);
    expect(find.text('El ajedrez es un juego de estrategia.'), findsOneWidget);
    expect(find.text('Paso 1 de 5'), findsOneWidget);

    final previous = tester.widget<AccessibleButton>(
      find.widgetWithText(AccessibleButton, LearningMessages.previous),
    );
    expect(previous.onPressed, isNull);

    await tester.ensureVisible(find.text(LearningMessages.next));
    await tester.tap(find.text(LearningMessages.next));
    await tester.pumpAndSettle();
    expect(find.text('Paso 2 de 5'), findsOneWidget);
    expect(find.text('El objetivo'), findsWidgets);
    expect(find.text('El jaque mate termina la partida.'), findsOneWidget);

    await tester.ensureVisible(find.text(LearningMessages.next));
    await tester.tap(find.text(LearningMessages.next));
    await tester.pumpAndSettle();
    expect(find.text('Paso 3 de 5'), findsOneWidget);
    expect(find.byType(ChessBoard), findsOneWidget);
    expect(
      find.bySemanticsLabel('Casilla g1, caballo blanco'),
      findsOneWidget,
    );
    await tester.tap(find.bySemanticsLabel('Casilla e2, peón blanco'));
    await tester.pump();
    expect(
      find.bySemanticsLabel('Casilla e2, peón blanco, seleccionada'),
      findsNothing,
    );

    await tester.ensureVisible(find.text(LearningMessages.next));
    await tester.tap(find.text(LearningMessages.next));
    await tester.pumpAndSettle();
    expect(find.text(LearningMessages.exerciseTitle), findsOneWidget);
    expect(find.text(LearningMessages.exerciseUnavailable), findsOneWidget);

    await tester.ensureVisible(find.text(LearningMessages.next));
    await tester.tap(find.text(LearningMessages.next));
    await tester.pumpAndSettle();
    expect(find.text('Paso 5 de 5'), findsOneWidget);
    expect(find.text(LearningMessages.quizTitle), findsOneWidget);
    expect(find.text(LearningMessages.quizUnavailable), findsOneWidget);
    expect(find.text(LearningMessages.finish), findsOneWidget);
    expect(find.text(LearningMessages.next), findsNothing);

    await tester.ensureVisible(find.text(LearningMessages.previous));
    await tester.tap(find.text(LearningMessages.previous));
    await tester.pumpAndSettle();
    expect(find.text('Paso 4 de 5'), findsOneWidget);

    expect(paths.any((path) => path.contains('/start')), isFalse);
    expect(paths.any((path) => path.contains('/progress')), isFalse);
    expect(paths.any((path) => path.contains('/complete')), isFalse);
  });

  testWidgets('invitado puede finalizar sin guardar', (tester) async {
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/learning/lessons') {
          return _json({'lessons': [_lessonJson()]});
        }
        return _json({
          'lesson': _lessonJson(
            steps: [
              _stepJson(
                id: 's1',
                order: 1,
                type: 'TEXT',
                title: 'Qué es el ajedrez',
                content: 'El ajedrez es un juego de estrategia.',
              ),
            ],
          ),
        });
      }),
      baseUrl: 'http://localhost:3001',
    );
    final auth = authFor(api);
    await pumpApp(tester, auth: auth, learning: learningFor(api, auth));
    await openLearn(tester);
    await openIntroAsGuest(tester);
    await tester.ensureVisible(find.text(LearningMessages.finish));
    await tester.tap(find.text(LearningMessages.finish));
    await tester.pumpAndSettle();
    expect(find.text(LearningMessages.lessonCompleted), findsOneWidget);
    expect(find.text(LearningMessages.lessonCompletedPraise), findsOneWidget);
    expect(find.text(LearningMessages.backToLessons), findsOneWidget);
    expect(find.text(LearningMessages.finish), findsNothing);
    await tester.tap(find.text(LearningMessages.backToLessons));
    await tester.pumpAndSettle();
    expect(find.text(LearningMessages.catalogTitle), findsWidgets);
  });

  testWidgets('usuario autenticado inicia, avanza y completa', (tester) async {
    final methods = <String>[];
    final api = ApiClient(
      client: MockClient((request) async {
        methods.add('${request.method} ${request.url.path}');
        if (request.url.path == '/api/learning/lessons') {
          return _json({'lessons': [_lessonJson()]});
        }
        if (request.url.path == '/api/learning/progress') {
          return _json({'progress': <Object>[]});
        }
        if (request.url.path == '/api/learning/lessons/l1/progress' &&
            request.method == 'GET') {
          return _json({
            'progress': _progressJson(
              status: 'NOT_STARTED',
              currentStep: 0,
              completedSteps: 0,
            ),
          });
        }
        if (request.url.path == '/api/learning/lessons/l1/start') {
          return _json({'progress': _progressJson()});
        }
        if (request.url.path == '/api/learning/lessons/l1/progress' &&
            request.method == 'PUT') {
          return _json({
            'progress': _progressJson(currentStep: 2, completedSteps: 2),
          });
        }
        if (request.url.path == '/api/learning/lessons/l1/complete') {
          return _json({'progress': _progressJson(status: 'COMPLETED')});
        }
        if (request.url.path == '/api/learning/lessons/l1') {
          return _json({
            'lesson': _lessonJson(
              steps: [
                _stepJson(
                  id: 's1',
                  order: 1,
                  type: 'TEXT',
                  title: 'Qué es el ajedrez',
                  content: 'El ajedrez es un juego de estrategia.',
                ),
                _stepJson(
                  id: 's2',
                  order: 2,
                  type: 'TEXT',
                  title: 'El objetivo',
                  content: 'Gana quien da jaque mate.',
                ),
              ],
            ),
          });
        }
        return _json({'message': 'no'}, 404);
      }),
      baseUrl: 'http://localhost:3001',
    );
    final auth = authFor(api, status: AuthStatus.authenticated);
    await pumpApp(tester, auth: auth, learning: learningFor(api, auth));
    await openLearn(tester);

    await tester.ensureVisible(find.text(LearningMessages.start));
    await tester.tap(find.text(LearningMessages.start));
    await tester.pumpAndSettle();
    expect(find.text('Paso 1 de 2'), findsOneWidget);

    await tester.ensureVisible(find.text(LearningMessages.next));
    await tester.tap(find.text(LearningMessages.next));
    await tester.pumpAndSettle();
    expect(find.text('Paso 2 de 2'), findsOneWidget);

    await tester.ensureVisible(find.text(LearningMessages.finish));
    await tester.tap(find.text(LearningMessages.finish));
    await tester.pumpAndSettle();
    expect(find.text(LearningMessages.lessonCompleted), findsOneWidget);

    expect(methods, contains('POST /api/learning/lessons/l1/start'));
    expect(methods, contains('PUT /api/learning/lessons/l1/progress'));
    expect(methods, contains('POST /api/learning/lessons/l1/complete'));
    expect(methods, contains('GET /api/learning/progress'));
  });

  testWidgets('error de sincronización no bloquea el contenido', (tester) async {
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/learning/lessons') {
          return _json({'lessons': [_lessonJson()]});
        }
        if (request.url.path == '/api/learning/progress') {
          return _json({'progress': <Object>[]});
        }
        if (request.url.path == '/api/learning/lessons/l1/progress' &&
            request.method == 'GET') {
          return _json({
            'progress': _progressJson(
              status: 'NOT_STARTED',
              currentStep: 0,
              completedSteps: 0,
            ),
          });
        }
        if (request.url.path.endsWith('/start')) {
          return _json({'progress': _progressJson()});
        }
        if (request.method == 'PUT') {
          throw Exception('socket');
        }
        return _json({
          'lesson': _lessonJson(
            steps: [
              _stepJson(
                id: 's1',
                order: 1,
                type: 'TEXT',
                title: 'Qué es el ajedrez',
                content: 'El ajedrez es un juego de estrategia.',
              ),
              _stepJson(
                id: 's2',
                order: 2,
                type: 'TEXT',
                title: 'El objetivo',
                content: 'Gana quien da jaque mate.',
              ),
            ],
          ),
        });
      }),
      baseUrl: 'http://localhost:3001',
    );
    final auth = authFor(api, status: AuthStatus.authenticated);
    await pumpApp(tester, auth: auth, learning: learningFor(api, auth));
    await openLearn(tester);
    await tester.tap(find.text(LearningMessages.start));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(LearningMessages.next));
    await tester.tap(find.text(LearningMessages.next));
    await tester.pumpAndSettle();

    expect(find.text('Paso 2 de 2'), findsOneWidget);
    expect(find.text(LearningMessages.syncOffline), findsOneWidget);
    expect(find.text('El objetivo'), findsWidgets);
  });

  testWidgets('401 de progreso no cierra la sesión', (tester) async {
    var unauthorized = false;
    final api = ApiClient(
      client: MockClient((request) async {
        if (request.url.path == '/api/learning/lessons') {
          return _json({'lessons': [_lessonJson()]});
        }
        if (request.url.path == '/api/learning/progress') {
          return _json({'progress': <Object>[]});
        }
        if (request.url.path == '/api/learning/lessons/l1/progress' &&
            request.method == 'GET') {
          return _json({
            'progress': _progressJson(
              status: 'NOT_STARTED',
              currentStep: 0,
              completedSteps: 0,
            ),
          });
        }
        if (request.url.path.endsWith('/start')) {
          return _json({'progress': _progressJson()});
        }
        if (request.method == 'PUT') {
          return _json({'message': 'No autorizado.'}, 401);
        }
        return _json({
          'lesson': _lessonJson(
            steps: [
              _stepJson(
                id: 's1',
                order: 1,
                type: 'TEXT',
                title: 'Qué es el ajedrez',
                content: 'El ajedrez es un juego de estrategia.',
              ),
              _stepJson(
                id: 's2',
                order: 2,
                type: 'TEXT',
                title: 'El objetivo',
                content: 'Gana quien da jaque mate.',
              ),
            ],
          ),
        });
      }),
      baseUrl: 'http://localhost:3001',
    );
    api.onUnauthorized = () => unauthorized = true;
    final auth = authFor(api, status: AuthStatus.authenticated);
    await pumpApp(tester, auth: auth, learning: learningFor(api, auth));
    await openLearn(tester);
    await tester.tap(find.text(LearningMessages.start));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(LearningMessages.next));
    await tester.tap(find.text(LearningMessages.next));
    await tester.pumpAndSettle();

    expect(unauthorized, isFalse);
    expect(auth.status, AuthStatus.authenticated);
    expect(find.text(LearningMessages.sessionUnavailable), findsOneWidget);
    expect(find.text('Paso 2 de 2'), findsOneWidget);
  });

  testWidgets('accesibilidad, texto grande y alto contraste', (tester) async {
    final a11y = AccessibilityController();
    addTearDown(a11y.dispose);
    a11y.setContrast(ContrastMode.high);
    a11y.setTextScale(TextScaleOption.veryLarge);

    final api = ApiClient(
      client: MockClient((request) async {
        return _json({'lessons': [_lessonJson()]});
      }),
      baseUrl: 'http://localhost:3001',
    );
    final auth = authFor(api);
    await pumpApp(
      tester,
      auth: auth,
      learning: learningFor(api, auth),
      a11y: a11y,
    );
    await openLearn(tester);

    final context = tester.element(find.byType(LearnScreen));
    expect(context.palette, AppPalette.highContrast);
    expect(MediaQuery.of(context).textScaler.scale(10), closeTo(14.5, 0.01));
    expect(find.text(LearningMessages.catalogTitle), findsWidgets);
    expect(find.text(LearningMessages.catalogSubtitle), findsOneWidget);
    expect(find.text(LearningMessages.start), findsOneWidget);
  });
}
