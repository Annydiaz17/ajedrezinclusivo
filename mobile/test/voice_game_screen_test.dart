import 'package:ajedrez_inclusivo/core/accessibility/accessibility_controller.dart';
import 'package:ajedrez_inclusivo/core/accessibility/accessibility_scope.dart';
import 'package:ajedrez_inclusivo/core/accessibility/accessibility_settings.dart';
import 'package:ajedrez_inclusivo/features/chess/services/chess_game_controller.dart';
import 'package:ajedrez_inclusivo/features/game/game_screen.dart';
import 'package:ajedrez_inclusivo/features/voice/services/fake_speech_output_service.dart';
import 'package:ajedrez_inclusivo/features/voice/services/fake_speech_service.dart';
import 'package:ajedrez_inclusivo/features/voice/voice_messages.dart';
import 'package:ajedrez_inclusivo/models/game_setup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpGame(
    WidgetTester tester, {
    required FakeSpeechService speech,
    required ChessGameController game,
    FakeSpeechOutputService? output,
    bool confirmMoves = true,
    bool voiceEnabled = false,
  }) async {
    await tester.binding.setSurfaceSize(const Size(420, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final accessibility = AccessibilityController(
      AccessibilitySettings(
        confirmMoves: confirmMoves,
        voiceEnabled: voiceEnabled,
      ),
    );
    addTearDown(accessibility.dispose);

    await tester.pumpWidget(
      AccessibilityScope(
        controller: accessibility,
        child: MaterialApp(
          home: GameScreen(
            setup: GameSetup.defaults(),
            controller: game,
            speechService: speech,
            speechOutput: output,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('muestra el botón Hablar movimiento', (tester) async {
    final speech = FakeSpeechService();
    final game = ChessGameController();
    addTearDown(game.dispose);

    await pumpGame(tester, speech: speech, game: game);

    expect(find.text(VoiceMessages.speakMoveLabel), findsOneWidget);
  });

  testWidgets('no inicia el micrófono si no es turno del usuario', (tester) async {
    final speech = FakeSpeechService();
    const mateFen =
        'rnb1kbnr/pppp1ppp/8/4p3/6Pq/5P2/PPPPP2P/RNBQKBNR w KQkq - 1 3';
    final game = ChessGameController.fromFen(mateFen);
    addTearDown(game.dispose);

    await pumpGame(tester, speech: speech, game: game);
    expect(game.canHumanMove, isFalse);

    final button = find.text(VoiceMessages.speakMoveLabel);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();

    expect(find.text(VoiceMessages.computerTurn), findsWidgets);
    expect(speech.isListening, isFalse);
  });

  testWidgets('con confirmMoves pide confirmación antes de mover', (tester) async {
    final speech = FakeSpeechService();
    final game = ChessGameController();
    addTearDown(game.dispose);

    await pumpGame(tester, speech: speech, game: game, confirmMoves: true);

    final button = find.text(VoiceMessages.speakMoveLabel);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();

    expect(find.text(VoiceMessages.stopListeningLabel), findsOneWidget);
    speech.emitFinal('peón de e2 a e4');
    await tester.pump();

    expect(find.textContaining('¿Confirmas el movimiento?'), findsWidgets);
    expect(game.halfMoveCount, 0);

    final confirm = find.text('Confirmar');
    await tester.ensureVisible(confirm);
    await tester.tap(confirm);
    await tester.pump();

    expect(game.halfMoveCount, 1);
    expect(game.lastMoveSan, 'e4');
  });

  testWidgets('tras entender el movimiento, decir sí lo ejecuta', (tester) async {
    final speech = FakeSpeechService();
    final game = ChessGameController();
    addTearDown(game.dispose);

    await pumpGame(tester, speech: speech, game: game, confirmMoves: true);

    final button = find.text(VoiceMessages.speakMoveLabel);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    speech.emitFinal('e2 a e4');
    await tester.pump();
    await tester.pump();

    expect(game.halfMoveCount, 0);
    speech.emitFinal('sí');
    await tester.pump();

    expect(game.lastMoveSan, 'e4');
  });

  testWidgets('sin confirmMoves ejecuta el movimiento reconocido', (tester) async {
    final speech = FakeSpeechService();
    final game = ChessGameController();
    addTearDown(game.dispose);

    await pumpGame(tester, speech: speech, game: game, confirmMoves: false);

    final button = find.text(VoiceMessages.speakMoveLabel);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    speech.emitFinal('e2 a e4');
    await tester.pump();

    expect(game.lastMoveSan, 'e4');
    expect(find.text('Confirmar'), findsNothing);
  });

  testWidgets('un movimiento ilegal muestra el mensaje correspondiente', (tester) async {
    final speech = FakeSpeechService();
    final game = ChessGameController();
    addTearDown(game.dispose);

    await pumpGame(tester, speech: speech, game: game, confirmMoves: false);

    final button = find.text(VoiceMessages.speakMoveLabel);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    speech.emitFinal('e2 a e5');
    await tester.pump();

    expect(game.halfMoveCount, 0);
    expect(find.text(VoiceMessages.illegal), findsWidgets);
  });

  testWidgets('el botón silenciar alterna voiceEnabled', (tester) async {
    final speech = FakeSpeechService();
    final game = ChessGameController();
    addTearDown(game.dispose);

    await pumpGame(tester, speech: speech, game: game);

    final activate = find.text('Activar voz');
    await tester.ensureVisible(activate);
    await tester.tap(activate);
    await tester.pump();

    expect(find.text('Silenciar voz'), findsOneWidget);
  });

  testWidgets('narra el movimiento y permite repetirlo', (tester) async {
    final speech = FakeSpeechService();
    final output = FakeSpeechOutputService();
    final game = ChessGameController();
    addTearDown(game.dispose);

    await pumpGame(
      tester,
      speech: speech,
      game: game,
      output: output,
      voiceEnabled: true,
      confirmMoves: false,
    );
    await tester.pump();

    expect(
      output.spoken.first,
      contains('Comienza la partida'),
    );

    await tester.tap(find.bySemanticsLabel(RegExp('Casilla e2')));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel(RegExp('Casilla e4')));
    await tester.pump();

    expect(
      output.spoken,
      contains('Movimiento realizado. Peón de e2 a e4.'),
    );

    final repeat = find.text('Repetir último mensaje');
    await tester.ensureVisible(repeat);
    await tester.tap(repeat);
    await tester.pump();

    expect(output.spoken.last, output.lastSpoken);
  });
}
