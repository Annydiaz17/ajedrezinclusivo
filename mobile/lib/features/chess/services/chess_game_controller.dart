import 'dart:math';

import 'package:chess_controller/chess_controller.dart' as cc;
import 'package:flutter/foundation.dart';

import '../../../models/ai_search_settings.dart';
import '../../../models/board_coord.dart';
import '../../../models/chess_board_position.dart';
import '../../../models/chess_piece.dart';
import '../../../models/game_play_state.dart';
import '../../../models/game_setup.dart';
import 'stockfish_engine.dart';
import 'stockfish_service.dart';
import 'uci_best_move.dart';

/// Capa de dominio sobre `chess_controller` (reglas) y Stockfish (solo sugerencia).
class ChessGameController extends ChangeNotifier {
  ChessGameController({
    GameSetup? setup,
    cc.Chess? engine,
    this._stockfish,
    Random? random,
  })  : setup = setup ?? GameSetup.defaults(),
        _chess = engine ??
            _engineFromSetup(setup ?? GameSetup.defaults()),
        humanColor = _resolveHumanColor(setup ?? GameSetup.defaults(), random) {
    final history = this.setup.resumeHistorySan;
    if (history.isNotEmpty) {
      _baseHistorySan = List<String>.from(history);
    }
    _stockfish?.addListener(_onStockfishChanged);
    _refreshDerivedState();
  }

  final GameSetup setup;
  final PieceColor humanColor;
  final cc.Chess _chess;
  final StockfishService? _stockfish;

  ChessBoardPosition _position = ChessBoardPosition.initial();
  PieceColor _turn = PieceColor.white;
  GamePlayStatus _status = GamePlayStatus.inProgress;
  List<String> _baseHistorySan = const [];
  List<String> _historySan = const [];
  String? _lastMoveSan;
  String _announcement = 'Partida iniciada. Turno de las blancas.';
  bool _disposed = false;
  int _searchGeneration = 0;
  LastMoveInfo? _lastMove;

  ChessBoardPosition get position => _position;
  PieceColor get turn => _turn;
  GamePlayStatus get status => _status;
  List<String> get historySan => _historySan;
  String? get lastMoveSan => _lastMoveSan;
  String get announcement => _announcement;
  LastMoveInfo? get lastMove => _lastMove;
  String get fen => _chess.fen;
  bool get isGameOver => _chess.game_over;
  int get halfMoveCount => _historySan.length;
  bool get hasComputerOpponent => _stockfish != null;
  PieceColor get computerColor =>
      humanColor == PieceColor.white ? PieceColor.black : PieceColor.white;

  /// Blancas abajo si el usuario juega blancas; negras abajo si juega negras.
  bool get whiteAtBottom => humanColor == PieceColor.white;

  bool get isComputerThinking =>
      _stockfish?.status == OpponentEngineStatus.thinking;

  OpponentEngineStatus get opponentStatus =>
      _stockfish?.status ?? OpponentEngineStatus.idle;

  String? get opponentError => _stockfish?.errorMessage;

  bool get canHumanMove {
    if (_disposed || isGameOver) return false;
    if (!hasComputerOpponent) return true;
    if (opponentStatus != OpponentEngineStatus.ready) return false;
    return _turn == humanColor;
  }

  PieceColor? get winner {
    if (_status != GamePlayStatus.checkmate) return null;
    return _turn == PieceColor.white ? PieceColor.black : PieceColor.white;
  }

  String get turnActorLabel {
    if (!hasComputerOpponent) {
      return _turn == PieceColor.white ? 'Blancas' : 'Negras';
    }
    if (isComputerThinking) return 'Computadora';
    return _turn == humanColor ? 'Tú' : 'Computadora';
  }

  String get humanColorLabel =>
      humanColor == PieceColor.white ? 'Blancas' : 'Negras';

  String get statusLabel {
    if (hasComputerOpponent && isComputerThinking) {
      return 'La computadora está pensando...';
    }
    if (_status == GamePlayStatus.checkmate && hasComputerOpponent) {
      return winner == humanColor
          ? 'Jaque mate. Ganaste.'
          : 'Jaque mate. Ganó la computadora.';
    }
    return _status.label(sideToMove: _turn, winner: winner);
  }

  String get turnLabel => turnActorLabel;

  List<String> get historyPairs {
    final lines = <String>[];
    for (var i = 0; i < _historySan.length; i += 2) {
      final moveNumber = (i ~/ 2) + 1;
      final white = _historySan[i];
      final black = i + 1 < _historySan.length ? _historySan[i + 1] : '';
      lines.add(
        black.isEmpty ? '$moveNumber. $white' : '$moveNumber. $white $black',
      );
    }
    return lines;
  }

  factory ChessGameController.fromFen(
    String fen, {
    GameSetup? setup,
    StockfishService? stockfish,
    List<String> historySan = const [],
  }) {
    final resolved = (setup ?? GameSetup.defaults());
    return ChessGameController(
      setup: GameSetup(
        color: resolved.color,
        difficulty: resolved.difficulty,
        remoteGameId: resolved.remoteGameId,
        resumeFen: fen,
        resumeHistorySan:
            historySan.isNotEmpty ? historySan : resolved.resumeHistorySan,
      ),
      stockfish: stockfish,
    );
  }

  static cc.Chess _engineFromSetup(GameSetup setup) {
    final fen = setup.resumeFen;
    if (fen != null && fen.isNotEmpty) {
      return cc.Chess.fromFEN(fen);
    }
    return cc.Chess();
  }

  /// Carga una posición existente sin recrear Stockfish ni el color humano.
  bool loadFromFen(String fen, {List<String> historySan = const []}) {
    if (_disposed) return false;
    _stockfish?.stopSearch();
    _searchGeneration++;
    final loaded = _chess.load(fen);
    if (!loaded) {
      _announcement = 'No se pudo cargar la posición.';
      notifyListeners();
      return false;
    }
    _baseHistorySan = List<String>.from(historySan);
    _lastMove = null;
    _refreshDerivedState();
    final side = _turn == PieceColor.white ? 'blancas' : 'negras';
    _announcement = 'Partida cargada. Es el turno de las $side.';
    notifyListeners();
    return true;
  }

  static PieceColor _resolveHumanColor(GameSetup setup, Random? random) {
    return switch (setup.color) {
      PieceColorChoice.white => PieceColor.white,
      PieceColorChoice.black => PieceColor.black,
      PieceColorChoice.random =>
        (random ?? Random()).nextBool() ? PieceColor.white : PieceColor.black,
    };
  }

  Future<void> startMatch({bool resumed = false}) async {
    if (_stockfish == null) return;
    if (!resumed) {
      _announcement = humanColor == PieceColor.white
          ? 'Partida iniciada. Es tu turno.'
          : 'Partida iniciada. La computadora mueve primero.';
      notifyListeners();
    }
    try {
      await _stockfish.initialize();
    } catch (_) {
      _announcement = 'No se pudo iniciar el oponente de computadora.';
      notifyListeners();
      return;
    }
    if (_disposed) return;
    if (_stockfish.hasError) {
      _announcement =
          _stockfish.errorMessage ?? 'No se pudo iniciar el oponente de computadora.';
      notifyListeners();
      return;
    }
    if (_turn == computerColor && !isGameOver) {
      await requestComputerMove();
    } else if (!resumed) {
      _announcement = 'Es tu turno.';
      notifyListeners();
    }
  }

  Future<void> retryOpponent() async {
    if (_stockfish == null) return;
    await startMatch();
  }

  void newGame() {
    _stockfish?.stopSearch();
    _searchGeneration++;
    _chess.reset();
    _baseHistorySan = const [];
    _lastMove = null;
    _announcement = hasComputerOpponent
        ? 'Partida reiniciada.'
        : 'Partida iniciada. Turno de las blancas.';
    _refreshDerivedState();
    notifyListeners();
    if (hasComputerOpponent) {
      // ignore: discarded_futures
      startMatch();
    }
  }

  void reset() => newGame();

  ChessPiece? pieceAt(BoardCoord coord) => _position.pieceAt(coord);

  MoveAttemptResult tryMove({
    required BoardCoord from,
    required BoardCoord to,
    PromotionChoice? promotion,
    bool fromComputer = false,
  }) {
    if (_chess.game_over) {
      return const MoveAttemptResult(
        type: MoveAttemptResultType.gameAlreadyOver,
        message: 'La partida ya ha terminado.',
      );
    }

    if (!fromComputer && hasComputerOpponent && !canHumanMove) {
      final message = isComputerThinking
          ? 'La computadora está pensando...'
          : 'No es tu turno.';
      return MoveAttemptResult(
        type: MoveAttemptResultType.wrongTurn,
        message: message,
      );
    }

    final originPiece = _chess.get(from.algebraic);
    if (originPiece == null) {
      return const MoveAttemptResult(
        type: MoveAttemptResultType.emptyOrigin,
        message: 'La casilla de origen está vacía.',
      );
    }

    final originColor = _mapColor(originPiece.color);
    if (originColor != _turn) {
      final side = originColor == PieceColor.white ? 'blancas' : 'negras';
      return MoveAttemptResult(
        type: MoveAttemptResultType.wrongTurn,
        message: 'No es el turno de las piezas $side.',
      );
    }

    if (!fromComputer &&
        hasComputerOpponent &&
        originColor != humanColor) {
      return const MoveAttemptResult(
        type: MoveAttemptResultType.wrongTurn,
        message: 'Esas piezas las mueve la computadora.',
      );
    }

    if (_requiresPromotion(from.algebraic, to.algebraic) && promotion == null) {
      return const MoveAttemptResult(
        type: MoveAttemptResultType.needsPromotion,
        message: 'Elige la pieza de promoción.',
      );
    }

    final movePayload = <String, String>{
      'from': from.algebraic,
      'to': to.algebraic,
      if (promotion != null) 'promotion': promotion.engineCode,
    };

    final fenBefore = _chess.fen;
    final ok = _chess.move(movePayload);
    if (!ok) {
      assert(_chess.fen == fenBefore, 'Un movimiento ilegal no debe mutar FEN');
      return const MoveAttemptResult(
        type: MoveAttemptResultType.illegal,
        message: 'Movimiento no válido. El tablero no cambió.',
      );
    }

    final sanList = _readHistorySan();
    final san = sanList.isNotEmpty ? sanList.last : null;
    final movedPiece = _mapPieceType(originPiece.type);
    final strippedSan = san?.replaceAll(RegExp(r'[+#]'), '') ?? '';
    final moveInfo = LastMoveInfo(
      piece: movedPiece,
      color: originColor,
      from: from.algebraic,
      to: to.algebraic,
      fromComputer: fromComputer,
      san: san,
      captured: san?.contains('x') ?? false,
      castleKingside: strippedSan == 'O-O',
      castleQueenside: strippedSan == 'O-O-O',
      promotion: promotion,
    );
    _lastMove = moveInfo;

    _refreshDerivedState();
    _announcement = _buildSuccessAnnouncement(
      piece: movedPiece,
      color: originColor,
      from: from.algebraic,
      to: to.algebraic,
      san: san,
      fromComputer: fromComputer,
    );
    notifyListeners();

    if (!fromComputer &&
        hasComputerOpponent &&
        !isGameOver &&
        _turn == computerColor) {
      // ignore: discarded_futures
      requestComputerMove();
    }

    return MoveAttemptResult(
      type: MoveAttemptResultType.success,
      message: _announcement,
      san: san,
      move: moveInfo,
    );
  }

  MoveAttemptResult tryMoveAlgebraic({
    required String from,
    required String to,
    PromotionChoice? promotion,
    bool fromComputer = false,
  }) {
    return tryMove(
      from: BoardCoord.parse(from),
      to: BoardCoord.parse(to),
      promotion: promotion,
      fromComputer: fromComputer,
    );
  }

  /// Enroque resuelto por `chess_controller` a partir del turno actual.
  MoveAttemptResult tryCastle({required bool kingside}) {
    final from = _turn == PieceColor.white ? 'e1' : 'e8';
    final to = kingside
        ? (_turn == PieceColor.white ? 'g1' : 'g8')
        : (_turn == PieceColor.white ? 'c1' : 'c8');
    return tryMoveAlgebraic(from: from, to: to);
  }

  Future<void> requestComputerMove() async {
    final stockfish = _stockfish;
    if (stockfish == null || _disposed || isGameOver) return;
    if (_turn != computerColor) return;

    final generation = ++_searchGeneration;
    _announcement = 'La computadora está pensando...';
    notifyListeners();

    final settings = AiSearchSettings.forDifficulty(setup.difficulty);
    final best = await stockfish.requestBestMove(fen: fen, settings: settings);
    if (_disposed || generation != _searchGeneration) return;

    if (best == null) {
      _announcement = stockfish.errorMessage ??
          'No se pudo obtener el movimiento de la computadora.';
      notifyListeners();
      return;
    }

    await applyComputerUciMove(best);
  }

  /// Valida el `bestmove` de Stockfish con `chess_controller` y actualiza.
  Future<MoveAttemptResult> applyComputerUciMove(UciBestMove best) async {
    final result = tryMoveAlgebraic(
      from: best.from,
      to: best.to,
      promotion: best.promotion,
      fromComputer: true,
    );
    if (!result.isSuccess) {
      _announcement =
          'No se pudo aplicar el movimiento de la computadora. La partida permanece segura.';
      notifyListeners();
    }
    return result;
  }

  bool undo() {
    if (hasComputerOpponent) {
      return undoHumanTurn();
    }
    return _undoOnce();
  }

  /// Deshace el turno completo (jugada humana + respuesta de IA) si aplica.
  bool undoHumanTurn() {
    if (_historySan.isEmpty) {
      _announcement = 'No hay movimientos para deshacer.';
      notifyListeners();
      return false;
    }
    _stockfish?.stopSearch();
    _searchGeneration++;

    var undone = _undoOnce(notify: false);
    if (!undone) {
      _announcement = 'No hay movimientos para deshacer.';
      notifyListeners();
      return false;
    }
    if (_historySan.isNotEmpty && _turn != humanColor) {
      _undoOnce(notify: false);
    }
    _announcement = canHumanMove
        ? 'Movimiento deshecho. Es tu turno.'
        : 'Movimiento deshecho.';
    notifyListeners();
    if (hasComputerOpponent && _turn == computerColor && !isGameOver) {
      // ignore: discarded_futures
      requestComputerMove();
    }
    return true;
  }

  bool _undoOnce({bool notify = true}) {
    final undone = _chess.undo();
    if (undone == null) {
      if (notify) {
        _announcement = 'No hay movimientos para deshacer.';
        notifyListeners();
      }
      return false;
    }
    _refreshDerivedState();
    if (notify) {
      _lastMove = null;
      _announcement =
          'Movimiento deshecho. Turno de las ${_turn == PieceColor.white ? 'blancas' : 'negras'}.';
      notifyListeners();
    }
    return true;
  }

  bool isLegalMove(BoardCoord from, BoardCoord to, {PromotionChoice? promotion}) {
    final probe = _chess.copy();
    final payload = <String, String>{
      'from': from.algebraic,
      'to': to.algebraic,
      if (promotion != null) 'promotion': promotion.engineCode,
    };
    return probe.move(payload);
  }

  void _onStockfishChanged() {
    if (_disposed) return;
    notifyListeners();
  }

  void _refreshDerivedState() {
    _position = _buildPosition();
    _turn = _chess.turn == cc.Color.WHITE ? PieceColor.white : PieceColor.black;
    _historySan = [..._baseHistorySan, ..._readHistorySan()];
    _lastMoveSan = _historySan.isEmpty ? null : _historySan.last;
    _status = _resolveStatus();
  }

  GamePlayStatus _resolveStatus() {
    if (_chess.in_checkmate) return GamePlayStatus.checkmate;
    if (_chess.in_stalemate) return GamePlayStatus.stalemate;
    if (_chess.in_draw) return GamePlayStatus.draw;
    if (_chess.in_check) return GamePlayStatus.check;
    return GamePlayStatus.inProgress;
  }

  ChessBoardPosition _buildPosition() {
    final map = <String, ChessPiece?>{};
    for (var file = 0; file < 8; file++) {
      for (var rank = 0; rank < 8; rank++) {
        final algebraic = '${String.fromCharCode(97 + file)}${rank + 1}';
        final enginePiece = _chess.get(algebraic);
        map[algebraic] = enginePiece == null ? null : _mapPiece(enginePiece);
      }
    }
    return ChessBoardPosition.fromMap(map);
  }

  List<String> _readHistorySan() {
    final history = _chess.getHistory();
    return history.map((move) => move.toString()).toList(growable: false);
  }

  bool _requiresPromotion(String from, String to) {
    final legal = _chess.moves({'asObjects': true});
    for (final move in legal) {
      if (move is! cc.Move) continue;
      if (move.fromAlgebraic == from &&
          move.toAlgebraic == to &&
          move.promotion != null) {
        return true;
      }
    }
    return false;
  }

  String _buildSuccessAnnouncement({
    required PieceType piece,
    required PieceColor color,
    required String from,
    required String to,
    required String? san,
    required bool fromComputer,
  }) {
    final pieceLabel = ChessPiece(type: piece, color: color).accessibilityLabel;
    if (fromComputer) {
      if (_status == GamePlayStatus.checkmate) {
        return 'La computadora mueve $pieceLabel de $from a $to. $statusLabel';
      }
      if (_status == GamePlayStatus.stalemate || _status == GamePlayStatus.draw) {
        return 'La computadora mueve $pieceLabel de $from a $to. $statusLabel';
      }
      if (_status == GamePlayStatus.check) {
        return 'La computadora mueve $pieceLabel de $from a $to. $statusLabel Es tu turno.';
      }
      return 'La computadora mueve $pieceLabel de $from a $to. Es tu turno.';
    }

    final buffer = StringBuffer(
      'Movimiento realizado: $pieceLabel de $from a $to.',
    );
    if (san != null) {
      buffer.write(' Notación: $san.');
    }
    if (_status == GamePlayStatus.checkmate ||
        _status == GamePlayStatus.stalemate ||
        _status == GamePlayStatus.draw) {
      buffer.write(' $statusLabel');
    } else if (hasComputerOpponent && _turn == computerColor) {
      buffer.write(' La computadora está pensando.');
    } else {
      final nextTurn = _turn == PieceColor.white ? 'blancas' : 'negras';
      buffer.write(' Turno de las $nextTurn.');
    }
    return buffer.toString();
  }

  ChessPiece _mapPiece(cc.Piece piece) {
    return ChessPiece(
      type: _mapPieceType(piece.type),
      color: _mapColor(piece.color),
    );
  }

  PieceColor _mapColor(cc.Color color) {
    return color == cc.Color.WHITE ? PieceColor.white : PieceColor.black;
  }

  PieceType _mapPieceType(cc.PieceType type) {
    if (type == cc.PieceType.PAWN) return PieceType.pawn;
    if (type == cc.PieceType.KNIGHT) return PieceType.knight;
    if (type == cc.PieceType.BISHOP) return PieceType.bishop;
    if (type == cc.PieceType.ROOK) return PieceType.rook;
    if (type == cc.PieceType.QUEEN) return PieceType.queen;
    return PieceType.king;
  }

  @override
  void dispose() {
    _disposed = true;
    _searchGeneration++;
    _stockfish?.removeListener(_onStockfishChanged);
    _stockfish?.dispose();
    super.dispose();
  }
}
