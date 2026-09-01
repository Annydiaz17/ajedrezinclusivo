import 'dart:async';

import 'package:ajedrez_inclusivo/core/accessibility/accessibility_controller.dart';
import 'package:ajedrez_inclusivo/core/accessibility/accessibility_scope.dart';
import 'package:ajedrez_inclusivo/core/accessibility/accessibility_settings.dart';
import 'package:ajedrez_inclusivo/features/ai/services/chess_tutor_service.dart';
import 'package:ajedrez_inclusivo/features/chess/chess_board.dart';
import 'package:ajedrez_inclusivo/features/chess/services/chess_game_controller.dart';
import 'package:ajedrez_inclusivo/features/game/game_screen.dart';
import 'package:ajedrez_inclusivo/features/voice/services/fake_speech_output_service.dart';
import 'package:ajedrez_inclusivo/features/voice/services/fake_speech_service.dart';
import 'package:ajedrez_inclusivo/models/chess_tutor_context.dart';
import 'package:ajedrez_inclusivo/models/game_setup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpGame(
    WidgetTester tester, {
    required ChessTutorService tutor,
    required ChessGameController game,
    FakeSpeechOutputService? output,
    bool voiceEnabled = false,
  }) async {
    await tester.binding.setSurfaceSize(const Size(420, 2200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final accessibility = AccessibilityController(
      AccessibilitySettings(voiceEnabled: voiceEnabled),
    );
    addTearDown(accessibility.dispose);

    await tester.pumpWidget(
      AccessibilityScope(
        controller: accessibility,
        child: MaterialApp(
          home: GameScreen(
            setup: GameSetup.defaults(),
            controller: game,
            speechService: FakeSpeechService(),
            speechOutput: output,
            chessTutor: tutor,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  Future<void> askQuestion(WidgetTester tester, String text) async {
    final field = find.byType(TextField);
    await tester.ensureVisible(field);
    await tester.enterText(field, text);
    final button = find.text('Preguntar al entrenador');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
  }

  testWidgets('envía la pregunta y muestra la respuesta', (tester) async {
    final game = ChessGameController();
    addTearDown(game.dispose);
    ChessTutorContext? sent;
    final tutor = ChessTutorService(
      send: (context) async {
        sent = context;
        return 'Tu jugada ocupa el centro.';
      },
    );
    addTearDown(tutor.dispose);

    await pumpGame(tester, tutor: tutor, game: game);
    await askQuestion(tester, '¿Qué es el enroque?');
    await tester.pumpAndSettle();

    expect(sent?.question, '¿Qué es el enroque?');
    expect(find.textContaining('Entrenador: Tu jugada ocupa el centro.'), findsOneWidget);
    expect(find.text('Escuchar explicación'), findsOneWidget);
  });

  testWidgets('muestra estado de carga mientras responde', (tester) async {
    final game = ChessGameController();
    addTearDown(game.dispose);
    final release = Completer<String>();
    final tutor = ChessTutorService(send: (_) => release.future);
    addTearDown(tutor.dispose);

    await pumpGame(tester, tutor: tutor, game: game);
    await askQuestion(tester, '¿Qué significa jaque?');

    expect(find.text('El entrenador está pensando...'), findsOneWidget);
    expect(tutor.isLoading, isTrue);

    final askButton = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Preguntar al entrenador'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(askButton.onPressed, isNull);

    release.complete('El jaque amenaza al rey.');
    await tester.pumpAndSettle();
    expect(find.textContaining('El jaque amenaza al rey.'), findsOneWidget);
  });

  testWidgets('muestra el error del entrenador', (tester) async {
    final game = ChessGameController();
    addTearDown(game.dispose);
    final tutor = ChessTutorService(
      send: (_) async {
        throw Exception('falló');
      },
    );
    addTearDown(tutor.dispose);

    await pumpGame(tester, tutor: tutor, game: game);
    await askQuestion(tester, '¿Cómo puedo mejorar?');
    await tester.pumpAndSettle();

    expect(find.text(coachUnavailableMessage), findsOneWidget);
    expect(find.text('Escuchar explicación'), findsNothing);
  });

  testWidgets('el botón escuchar explicación usa el TTS existente', (tester) async {
    final game = ChessGameController();
    addTearDown(game.dispose);
    final output = FakeSpeechOutputService();
    final tutor = ChessTutorService(
      send: (_) async => 'El centro es importante.',
    );
    addTearDown(tutor.dispose);

    await pumpGame(
      tester,
      tutor: tutor,
      game: game,
      output: output,
      voiceEnabled: true,
    );
    await tester.pump();
    await askQuestion(tester, '¿Por qué el centro importa?');
    await tester.pumpAndSettle();

    final listen = find.text('Escuchar explicación');
    await tester.ensureVisible(listen);
    await tester.tap(listen);
    await tester.pump();

    expect(output.spoken, contains('El centro es importante.'));
  });

  testWidgets('preguntar al entrenador no bloquea el tablero', (tester) async {
    final game = ChessGameController();
    addTearDown(game.dispose);
    final release = Completer<String>();
    final tutor = ChessTutorService(send: (_) => release.future);
    addTearDown(tutor.dispose);

    await pumpGame(tester, tutor: tutor, game: game);
    await askQuestion(tester, 'Explícame esta posición.');

    expect(find.text('El entrenador está pensando...'), findsOneWidget);

    final board = tester.widget<ChessBoard>(find.byType(ChessBoard));
    expect(board.interactive, isTrue);
    expect(game.canHumanMove, isTrue);

    await tester.tap(find.bySemanticsLabel(RegExp('Casilla e2')));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel(RegExp('Casilla e4')));
    await tester.pump();

    expect(game.lastMoveSan, 'e4');

    release.complete('Sigue jugando con normalidad.');
    await tester.pumpAndSettle();
  });

  testWidgets('una respuesta vacía se muestra como error', (tester) async {
    final game = ChessGameController();
    addTearDown(game.dispose);
    final tutor = ChessTutorService(send: (_) async => '');
    addTearDown(tutor.dispose);

    await pumpGame(tester, tutor: tutor, game: game);
    await askQuestion(tester, '¿Qué es un peón?');
    await tester.pumpAndSettle();

    expect(find.text(coachUnavailableMessage), findsOneWidget);
    expect(find.text('Escuchar explicación'), findsNothing);
  });

  testWidgets('un timeout muestra que el entrenador tardó demasiado', (tester) async {
    final game = ChessGameController();
    addTearDown(game.dispose);
    final tutor = ChessTutorService(
      timeout: const Duration(milliseconds: 40),
      send: (_) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return 'tarde';
      },
    );
    addTearDown(tutor.dispose);

    await pumpGame(tester, tutor: tutor, game: game);
    await askQuestion(tester, '¿Qué es un peón?');
    await tester.pumpAndSettle();

    expect(find.text(coachTimeoutMessage), findsOneWidget);
  });
}
