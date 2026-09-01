import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:stockfish/stockfish.dart';

import 'stockfish_engine.dart';

/// Adaptador del paquete `stockfish` 1.8.1 (FFI nativo Android/iOS).
///
/// API real utilizada:
/// - `stockfishAsync()`
/// - `state` (`ValueListenable<StockfishState>`)
/// - `stdin = 'uci'`
/// - `stdout` (`Stream<String>`)
/// - `dispose()` (envía `quit`)
class NativeStockfishEngine implements StockfishEngine {
  Stockfish? _engine;
  StreamSubscription<String>? _nativeStdout;
  final _stdout = StreamController<String>.broadcast();
  final _state = ValueNotifier<OpponentEngineStatus>(OpponentEngineStatus.idle);

  @override
  ValueListenable<OpponentEngineStatus> get state => _state;

  @override
  Stream<String> get stdout => _stdout.stream;

  @override
  set stdin(String command) {
    final engine = _engine;
    if (engine == null) return;
    if (engine.state.value != StockfishState.ready) return;
    engine.stdin = command;
  }

  @override
  Future<void> start() async {
    final existing = _engine;
    if (existing != null && existing.state.value == StockfishState.ready) {
      _state.value = OpponentEngineStatus.ready;
      return;
    }

    _state.value = OpponentEngineStatus.initializing;
    try {
      final engine = await stockfishAsync();
      _engine = engine;
      await _nativeStdout?.cancel();
      _nativeStdout = engine.stdout.listen(_stdout.add);
      engine.state.addListener(_syncNativeState);
      _syncNativeState();
      if (engine.state.value == StockfishState.error) {
        throw StateError('Stockfish nativo en estado error');
      }
      _state.value = OpponentEngineStatus.ready;
    } catch (_) {
      _state.value = OpponentEngineStatus.error;
      rethrow;
    }
  }

  void _syncNativeState() {
    final native = _engine?.state.value;
    _state.value = switch (native) {
      StockfishState.starting => OpponentEngineStatus.initializing,
      StockfishState.ready => OpponentEngineStatus.ready,
      StockfishState.error => OpponentEngineStatus.error,
      StockfishState.disposed => OpponentEngineStatus.disposed,
      null => OpponentEngineStatus.error,
    };
  }

  @override
  void dispose() {
    final engine = _engine;
    _engine = null;
    _nativeStdout?.cancel();
    _nativeStdout = null;
    if (engine != null) {
      engine.state.removeListener(_syncNativeState);
      try {
        engine.dispose();
      } catch (_) {}
    }
    if (!_stdout.isClosed) {
      _stdout.close();
    }
    _state.value = OpponentEngineStatus.disposed;
  }
}
