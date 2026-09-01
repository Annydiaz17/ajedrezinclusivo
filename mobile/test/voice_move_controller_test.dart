import 'package:ajedrez_inclusivo/features/chess/services/chess_game_controller.dart';
import 'package:ajedrez_inclusivo/features/voice/models/parsed_chess_command.dart';
import 'package:ajedrez_inclusivo/features/voice/parsers/chess_voice_parser.dart';
import 'package:ajedrez_inclusivo/features/voice/services/fake_speech_service.dart';
import 'package:ajedrez_inclusivo/features/voice/services/voice_move_controller.dart';
import 'package:ajedrez_inclusivo/features/voice/voice_messages.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('VoiceMoveController', () {
    test('un resultado parcial no entrega comando', () async {
      final speech = FakeSpeechService();
      final voice = VoiceMoveController(speech);
      addTearDown(voice.dispose);
      ParsedChessCommand? executed;
      voice.onReadyToExecute = (command) => executed = command;

      await voice.toggleListening(canHumanMove: true, confirmMoves: false);
      speech.emitPartial('mueve el peón de e2');

      expect(executed, isNull);
      expect(voice.isListening, isTrue);
      expect(voice.recognizedText, 'mueve el peón de e2');
    });

    test('el resultado final se interpreta y se entrega sin confirmación', () async {
      final speech = FakeSpeechService();
      final voice = VoiceMoveController(speech);
      addTearDown(voice.dispose);
      ParsedChessCommand? executed;
      voice.onReadyToExecute = (command) => executed = command;

      await voice.toggleListening(canHumanMove: true, confirmMoves: false);
      speech.emitFinal('peón de e2 a e4');

      expect(executed, isNotNull);
      expect(executed!.from, 'e2');
      expect(executed!.to, 'e4');
      expect(voice.awaitingConfirmation, isFalse);
    });

    test('pide confirmación cuando confirmMoves es true', () async {
      final speech = FakeSpeechService();
      final voice = VoiceMoveController(speech);
      addTearDown(voice.dispose);
      ParsedChessCommand? executed;
      voice.onReadyToExecute = (command) => executed = command;

      await voice.toggleListening(canHumanMove: true, confirmMoves: true);
      speech.emitFinal('peón de e2 a e4');

      expect(executed, isNull);
      expect(voice.awaitingConfirmation, isTrue);
      expect(voice.message, contains('¿Confirmas el movimiento?'));

      voice.confirmPending();
      expect(executed!.from, 'e2');
      expect(executed!.to, 'e4');
    });

    test('decir sí confirma el movimiento pendiente', () async {
      final speech = FakeSpeechService();
      final voice = VoiceMoveController(speech);
      addTearDown(voice.dispose);
      ParsedChessCommand? executed;
      voice.onReadyToExecute = (command) => executed = command;

      await voice.toggleListening(canHumanMove: true, confirmMoves: true);
      speech.emitFinal('e2 a e4');
      expect(voice.awaitingConfirmation, isTrue);
      expect(executed, isNull);

      await voice.listenForConfirmation();
      speech.emitFinal('sí');

      expect(executed, isNotNull);
      expect(executed!.from, 'e2');
      expect(executed!.to, 'e4');
      expect(voice.awaitingConfirmation, isFalse);
    });

    test('repetir el mismo movimiento confirma el pendiente', () async {
      final speech = FakeSpeechService();
      final voice = VoiceMoveController(speech);
      addTearDown(voice.dispose);
      ParsedChessCommand? executed;
      voice.onReadyToExecute = (command) => executed = command;

      await voice.toggleListening(canHumanMove: true, confirmMoves: true);
      speech.emitFinal('e2 a e4');
      await voice.listenForConfirmation();
      speech.emitFinal('e2 a e4');

      expect(executed, isNotNull);
      expect(executed!.from, 'e2');
      expect(executed!.to, 'e4');
    });

    test('una segunda escucha no borra el movimiento pendiente', () async {
      final speech = FakeSpeechService();
      final voice = VoiceMoveController(speech);
      addTearDown(voice.dispose);

      await voice.toggleListening(canHumanMove: true, confirmMoves: true);
      speech.emitFinal('e2 a e4');
      expect(voice.pendingCommand, isNotNull);

      await voice.toggleListening(canHumanMove: true, confirmMoves: true);
      expect(voice.awaitingConfirmation, isTrue);
      expect(voice.pendingCommand!.from, 'e2');
      expect(voice.isListening, isTrue);
    });

    test('decir no cancela el movimiento pendiente', () async {
      final speech = FakeSpeechService();
      final voice = VoiceMoveController(speech);
      addTearDown(voice.dispose);
      var executed = false;
      voice.onReadyToExecute = (_) => executed = true;

      await voice.toggleListening(canHumanMove: true, confirmMoves: true);
      speech.emitFinal('e2 a e4');
      await voice.listenForConfirmation();
      speech.emitFinal('no');

      expect(executed, isFalse);
      expect(voice.awaitingConfirmation, isFalse);
    });

    test('cancelar confirmación no entrega el comando', () async {
      final speech = FakeSpeechService();
      final voice = VoiceMoveController(speech);
      addTearDown(voice.dispose);
      var executed = false;
      voice.onReadyToExecute = (_) => executed = true;

      await voice.toggleListening(canHumanMove: true, confirmMoves: true);
      speech.emitFinal('e2 a e4');
      voice.cancelPending();

      expect(executed, isFalse);
      expect(voice.awaitingConfirmation, isFalse);
    });

    test('no inicia escucha si no es turno del usuario', () async {
      final speech = FakeSpeechService();
      final voice = VoiceMoveController(speech);
      addTearDown(voice.dispose);

      await voice.toggleListening(canHumanMove: false, confirmMoves: false);

      expect(speech.isListening, isFalse);
      expect(voice.message, VoiceMessages.computerTurn);
    });

    test('texto vacío produce mensaje de no escuché', () async {
      final speech = FakeSpeechService();
      final voice = VoiceMoveController(speech);
      addTearDown(voice.dispose);

      await voice.toggleListening(canHumanMove: true, confirmMoves: false);
      speech.emitFinal('  ');

      expect(voice.message, VoiceMessages.noSpeech);
    });

    test('frase inválida no entrega comando', () async {
      final speech = FakeSpeechService();
      final voice = VoiceMoveController(speech);
      addTearDown(voice.dispose);
      var executed = false;
      voice.onReadyToExecute = (_) => executed = true;

      await voice.toggleListening(canHumanMove: true, confirmMoves: false);
      speech.emitFinal('hola');

      expect(executed, isFalse);
      expect(voice.message, VoiceMessages.unidentified);
    });

    test('el comando parseado se envía al ChessGameController', () {
      const parser = ChessVoiceParser();
      final parsed = parser.parse('peón de e2 a e4').command!;
      final game = ChessGameController();
      addTearDown(game.dispose);
      final result = game.tryMoveAlgebraic(from: parsed.from!, to: parsed.to!);
      expect(result.isSuccess, isTrue);
      expect(game.lastMoveSan, 'e4');
    });

    test('un movimiento ilegal lo decide el motor, no el parser', () {
      const parser = ChessVoiceParser();
      final parsed = parser.parse('e2 a e5').command!;
      expect(parsed.from, 'e2');
      expect(parsed.to, 'e5');

      final game = ChessGameController();
      addTearDown(game.dispose);
      final result = game.tryMoveAlgebraic(from: parsed.from!, to: parsed.to!);
      expect(result.isSuccess, isFalse);
    });
  });
}
