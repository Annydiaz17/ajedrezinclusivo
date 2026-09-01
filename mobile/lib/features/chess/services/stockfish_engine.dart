import 'package:flutter/foundation.dart';

/// Estados del oponente IA (independientes del paquete nativo).
enum OpponentEngineStatus {
  idle,
  initializing,
  ready,
  thinking,
  error,
  disposed,
}

/// Puente UCI mínimo. Permite tests sin el binario nativo de Stockfish.
abstract class StockfishEngine {
  ValueListenable<OpponentEngineStatus> get state;

  Stream<String> get stdout;

  set stdin(String command);

  Future<void> start();

  void dispose();
}
