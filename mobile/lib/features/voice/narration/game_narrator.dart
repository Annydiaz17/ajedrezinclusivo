import '../../../models/chess_piece.dart';
import '../../../models/game_play_state.dart';
import '../services/speech_output_service.dart';
import 'move_narration.dart';

/// Decide qué narrar. No conoce `flutter_tts`.
class GameNarrator {
  GameNarrator(this._output);

  final SpeechOutputService _output;

  Future<void> matchStart({
    required PieceColor humanColor,
    required bool hasComputerOpponent,
    required bool computerMovesFirst,
  }) async {
    await _output.speak(
      MoveNarration.matchStart(
        humanColor: humanColor,
        hasComputerOpponent: hasComputerOpponent,
      ),
      priority: SpeechPriority.medium,
    );
    if (computerMovesFirst) {
      await _output.speak(
        MoveNarration.computerOpens,
        priority: SpeechPriority.medium,
      );
    } else {
      await _output.speak(MoveNarration.yourTurn, priority: SpeechPriority.low);
    }
  }

  Future<void> userMove({
    required LastMoveInfo move,
    required GamePlayStatus status,
    required PieceColor sideToMove,
    required bool? humanWon,
  }) {
    return _narrateMove(
      phrase: MoveNarration.userMove(move),
      status: status,
      sideToMove: sideToMove,
      fromComputer: false,
      humanWon: humanWon,
    );
  }

  Future<void> computerMove({
    required LastMoveInfo move,
    required GamePlayStatus status,
    required PieceColor sideToMove,
    required bool? humanWon,
  }) {
    return _narrateMove(
      phrase: MoveNarration.computerMove(move),
      status: status,
      sideToMove: sideToMove,
      fromComputer: true,
      humanWon: humanWon,
    );
  }

  Future<void> illegal() {
    return _output.speak(MoveNarration.illegal, priority: SpeechPriority.high);
  }

  Future<void> promotionPrompt() {
    return _output.speak(
      MoveNarration.promotionPrompt,
      priority: SpeechPriority.high,
    );
  }

  Future<void> computerThinking() {
    return _output.speak(
      MoveNarration.computerThinking,
      priority: SpeechPriority.low,
    );
  }

  Future<void> gameLoaded({
    required PieceColor sideToMove,
    bool computerToMove = false,
  }) {
    if (computerToMove) {
      return _output.speak(
        'Partida cargada. La computadora continúa.',
        priority: SpeechPriority.medium,
      );
    }
    final side = sideToMove == PieceColor.white ? 'blancas' : 'negras';
    return _output.speak(
      'Partida cargada. Es el turno de las $side.',
      priority: SpeechPriority.medium,
    );
  }

  Future<void> _narrateMove({
    required String phrase,
    required GamePlayStatus status,
    required PieceColor sideToMove,
    required bool fromComputer,
    required bool? humanWon,
  }) async {
    await _output.speak(phrase, priority: SpeechPriority.medium);

    switch (status) {
      case GamePlayStatus.check:
        await _output.speak(
          MoveNarration.check(sideToMove),
          priority: SpeechPriority.medium,
        );
      case GamePlayStatus.checkmate:
        await _output.speak(
          MoveNarration.checkmate(humanWon: humanWon),
          priority: SpeechPriority.high,
        );
        return;
      case GamePlayStatus.stalemate:
      case GamePlayStatus.draw:
        await _output.speak(MoveNarration.draw, priority: SpeechPriority.high);
        return;
      case GamePlayStatus.inProgress:
        break;
    }

    if (fromComputer) {
      await _output.speak(MoveNarration.yourTurn, priority: SpeechPriority.low);
    }
  }
}
