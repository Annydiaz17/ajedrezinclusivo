import 'dart:async';

import 'package:flutter/foundation.dart';

import 'stockfish_engine.dart';
import 'uci_best_move.dart';
import '../../../models/ai_search_settings.dart';

/// Capa UCI sobre Stockfish. La UI no usa el paquete nativo directamente.
class StockfishService extends ChangeNotifier {
  StockfishService({required this._engine});

  final StockfishEngine _engine;
  StreamSubscription<String>? _stdoutSub;

  OpponentEngineStatus _status = OpponentEngineStatus.idle;
  String? _errorMessage;
  Completer<void>? _uciOk;
  Completer<void>? _readyOk;
  Completer<UciBestMove?>? _bestMove;

  OpponentEngineStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isReady => _status == OpponentEngineStatus.ready;
  bool get isThinking => _status == OpponentEngineStatus.thinking;
  bool get hasError => _status == OpponentEngineStatus.error;

  Future<void> initialize({
    Duration timeout = const Duration(seconds: 12),
  }) async {
    if (_status == OpponentEngineStatus.disposed) {
      throw StateError('StockfishService ya fue liberado.');
    }
    if (_status == OpponentEngineStatus.ready) {
      return;
    }
    _setStatus(OpponentEngineStatus.initializing);
    _errorMessage = null;

    try {
      await _engine.start().timeout(timeout);
      await _stdoutSub?.cancel();
      _stdoutSub = _engine.stdout.listen(_onStdout);

      _uciOk = Completer<void>();
      _engine.stdin = 'uci';
      await _uciOk!.future.timeout(timeout);

      _readyOk = Completer<void>();
      _engine.stdin = 'isready';
      await _readyOk!.future.timeout(timeout);

      _setStatus(OpponentEngineStatus.ready);
    } on TimeoutException {
      _fail('No se pudo iniciar el oponente de computadora.');
    } catch (_) {
      _fail('No se pudo iniciar el oponente de computadora.');
    }
  }

  Future<UciBestMove?> requestBestMove({
    required String fen,
    required AiSearchSettings settings,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    if (_status == OpponentEngineStatus.error ||
        _status == OpponentEngineStatus.disposed) {
      return null;
    }
    if (_status == OpponentEngineStatus.thinking) {
      stopSearch();
    }
    if (_status != OpponentEngineStatus.ready &&
        _status != OpponentEngineStatus.thinking) {
      return null;
    }

    _bestMove = Completer<UciBestMove?>();
    _setStatus(OpponentEngineStatus.thinking);
    _engine.stdin = 'position fen $fen';
    _engine.stdin = settings.goCommand;

    try {
      final move = await _bestMove!.future.timeout(timeout);
      if (_status != OpponentEngineStatus.disposed &&
          _status != OpponentEngineStatus.error) {
        _setStatus(OpponentEngineStatus.ready);
      }
      return move;
    } on TimeoutException {
      stopSearch();
      _fail('El oponente de computadora tardó demasiado en responder.');
      return null;
    }
  }

  void stopSearch() {
    if (_status == OpponentEngineStatus.disposed) return;
    _engine.stdin = 'stop';
    if (_bestMove != null && !_bestMove!.isCompleted) {
      _bestMove!.complete(null);
    }
    if (_status == OpponentEngineStatus.thinking) {
      _setStatus(OpponentEngineStatus.ready);
    }
  }

  @override
  void dispose() {
    stopSearch();
    _stdoutSub?.cancel();
    _stdoutSub = null;
    _engine.dispose();
    _setStatus(OpponentEngineStatus.disposed);
    super.dispose();
  }

  void _onStdout(String line) {
    final trimmed = line.trim();
    if (trimmed == 'uciok') {
      _completeOnce(_uciOk);
      return;
    }
    if (trimmed == 'readyok') {
      _completeOnce(_readyOk);
      return;
    }
    if (trimmed.startsWith('bestmove')) {
      final parsed = UciBestMove.tryParse(trimmed);
      if (_bestMove != null && !_bestMove!.isCompleted) {
        _bestMove!.complete(parsed);
      }
    }
  }

  void _completeOnce(Completer<void>? completer) {
    if (completer != null && !completer.isCompleted) {
      completer.complete();
    }
  }

  void _fail(String message) {
    _errorMessage = message;
    _setStatus(OpponentEngineStatus.error);
  }

  void _setStatus(OpponentEngineStatus next) {
    if (_status == next) return;
    _status = next;
    notifyListeners();
  }
}
