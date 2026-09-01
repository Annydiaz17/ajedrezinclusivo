import 'dart:convert';

import 'package:ajedrez_inclusivo/app.dart';
import 'package:ajedrez_inclusivo/core/accessibility/accessibility_controller.dart';
import 'package:ajedrez_inclusivo/core/accessibility/accessibility_settings.dart';
import 'package:ajedrez_inclusivo/core/navigation/app_routes.dart';
import 'package:ajedrez_inclusivo/core/network/api_client.dart';
import 'package:ajedrez_inclusivo/features/auth/services/auth_controller.dart';
import 'package:ajedrez_inclusivo/features/chess/chess_board.dart';
import 'package:ajedrez_inclusivo/features/learning/learning_messages.dart';
import 'package:ajedrez_inclusivo/features/learning/services/learning_controller.dart';
import 'package:ajedrez_inclusivo/features/learning/services/learning_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  LearningController emptyLearning(AuthController auth) {
    final api = ApiClient(
      client: MockClient((request) async {
        return http.Response(
          jsonEncode({'lessons': <Object>[], 'progress': <Object>[]}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
      baseUrl: 'http://localhost:3001',
    );
    final learning = LearningController(
      service: LearningService(api),
      auth: auth,
    );
    addTearDown(learning.dispose);
    return learning;
  }

  AuthController guest() {
    final auth = guestAuthController();
    addTearDown(auth.dispose);
    return auth;
  }

  testWidgets('pantalla de inicio muestra acciones principales', (tester) async {
    await tester.pumpWidget(AjedrezInclusivoApp(authController: guest()));
    await tester.pump();

    expect(find.text("S'kaqe"), findsWidgets);
    expect(
      find.text('Juega, aprende y disfruta del ajedrez de forma accesible.'),
      findsOneWidget,
    );
    expect(find.text('Nueva partida'), findsOneWidget);
    expect(find.text('Mis partidas'), findsNothing);
    expect(
      find.textContaining('Las partidas se guardan cuando inicias sesión'),
      findsOneWidget,
    );
    expect(find.text('Aprender ajedrez'), findsOneWidget);
    expect(find.text('Configuración'), findsOneWidget);
    expect(find.text('Ayuda'), findsOneWidget);
  });

  testWidgets('navegación a nueva partida y comenzar partida', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(AjedrezInclusivoApp(authController: guest()));
    await tester.pump();

    await tester.tap(find.text('Nueva partida'));
    await tester.pumpAndSettle();

    expect(find.text('Preparar nueva partida'), findsOneWidget);
    expect(find.text('Blancas'), findsOneWidget);
    expect(find.text('Principiante'), findsOneWidget);

    final startButton = find.text('Comenzar partida');
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await tester.pumpAndSettle();

    expect(find.text('Partida de ajedrez'), findsOneWidget);
    expect(find.byType(ChessBoard), findsOneWidget);
    expect(find.text('Blancas'), findsWidgets);
    expect(find.text('Deshacer movimiento'), findsOneWidget);
    expect(find.text('Reiniciar partida'), findsOneWidget);
  });

  testWidgets('configuración cambia contraste y tamaño de texto', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final controller = AccessibilityController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      AjedrezInclusivoApp(
        controller: controller,
        authController: guest(),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Configuración'));
    await tester.pumpAndSettle();

    expect(find.text('Configuración de accesibilidad'), findsOneWidget);

    final highContrast = find.text('Alto contraste');
    await tester.ensureVisible(highContrast);
    await tester.tap(highContrast);
    await tester.pumpAndSettle();

    expect(controller.settings.contrast, ContrastMode.high);
    expect(controller.settings.highContrast, isTrue);

    final veryLarge = find.text('Muy grande');
    await tester.ensureVisible(veryLarge);
    await tester.tap(veryLarge);
    await tester.pumpAndSettle();

    expect(controller.settings.textScale, TextScaleOption.veryLarge);
  });

  testWidgets('rutas de aprender y ayuda están disponibles', (tester) async {
    await tester.binding.setSurfaceSize(const Size(420, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final auth = guest();
    await tester.pumpWidget(
      AjedrezInclusivoApp(
        authController: auth,
        learningController: emptyLearning(auth),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Aprender ajedrez'));
    await tester.pumpAndSettle();
    expect(find.text('Aprender ajedrez'), findsWidgets);
    expect(find.text(LearningMessages.catalogSubtitle), findsOneWidget);
    expect(find.text(LearningMessages.emptyLessons), findsOneWidget);
    expect(find.text('Rey'), findsNothing);

    await tester.tap(find.byTooltip('Volver'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ayuda'));
    await tester.pumpAndSettle();
    expect(find.textContaining('comandos de voz'), findsOneWidget);
    expect(find.textContaining('Jugar partida'), findsOneWidget);
  });

  testWidgets('AppRoutes define las rutas esperadas', (tester) async {
    expect(AppRoutes.home, '/');
    expect(AppRoutes.newGame, '/partida/nueva');
    expect(AppRoutes.game, '/partida');
    expect(AppRoutes.games, '/partidas');
    expect(AppRoutes.statistics, '/estadisticas');
    expect(AppRoutes.learn, '/aprender');
    expect(AppRoutes.lesson('l1'), '/aprender/leccion/l1');
    expect(AppRoutes.settings, '/configuracion');
    expect(AppRoutes.help, '/ayuda');
    expect(
      AppRoutes.routes.keys,
      containsAll([
        AppRoutes.home,
        AppRoutes.newGame,
        AppRoutes.game,
        AppRoutes.games,
        AppRoutes.statistics,
        AppRoutes.learn,
        AppRoutes.settings,
        AppRoutes.help,
      ]),
    );
  });
}
