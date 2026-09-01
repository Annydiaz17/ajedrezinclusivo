import 'dart:async';

import 'package:flutter/foundation.dart';

import 'stockfish_engine.dart';
import 'uci_best_move.dart';

/// Motor UCI simulado para tests (sin binario nativo).
class FakeStockfishEngine implements StockfishEngine {
  FakeStockfishEngine({
    this.failToStart = false,
    this.nextBestMove = 'e7e5',
    this.responseDelay = Duration.zero,
  });

  bool failToStart;
  String? nextBestMove;
  Duration responseDelay;

  final List<String> commands = <String>[];
  bool disposed = false;

  final _state = ValueNotifier<OpponentEngineStatus>(OpponentEngineStatus.idle);
  final _stdout = StreamController<String>.broadcast();

  @override
  ValueListenable<OpponentEngineStatus> get state => _state;

  @override
  Stream<String> get stdout => _stdout.stream;

  @override
  set stdin(String command) {
    if (disposed) return;
    commands.add(command);
    if (command == 'uci') {
      _stdout.add('uciok');
    } else if (command == 'isready') {
      _stdout.add('readyok');
    } else if (command.startsWith('go ')) {
      Future<void>.delayed(responseDelay, () {
        if (disposed) return;
        final move = nextBestMove;
        if (move == null) {
          _stdout.add('bestmove (none)');
        } else {
          _stdout.add('bestmove $move');
        }
      });
    }
  }

  @override
  Future<void> start() async {
    if (failToStart) {
      _state.value = OpponentEngineStatus.error;
      throw StateError('Fake engine failed to start');
    }
    _state.value = OpponentEngineStatus.ready;
  }

  @override
  void dispose() {
    disposed = true;
    _state.value = OpponentEngineStatus.disposed;
    _stdout.close();
  }

  /// Útil para inspeccionar FEN enviado en tests.
  String? get lastPositionFen {
    for (var i = commands.length - 1; i >= 0; i--) {
      final command = commands[i];
      if (command.startsWith('position fen ')) {
        return command.substring('position fen '.length);
      }
    }
    return null;
  }
}

/// Reexport para tests de parsing.
typedef ParsedUciMove = UciBestMove;
