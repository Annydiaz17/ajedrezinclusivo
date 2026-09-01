import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../../../models/chess_piece.dart';
import '../../../models/game_setup.dart';
import '../../auth/services/auth_controller.dart';
import '../models/game.dart';
import '../models/move_sync.dart';
import 'game_service.dart';

class _TrackedMove {
  _TrackedMove(this.input, this.status);

  SaveMoveInput input;
  MoveSyncStatus status;
}

/// Estado de partidas remotas. No duplica AuthController.
class GameController extends ChangeNotifier {
  GameController({
    required this._service,
    required this._auth,
  }) {
    _auth.addListener(_onAuthChanged);
  }

  final GameService _service;
  final AuthController _auth;

  static const int pageSize = 20;

  bool _loading = false;
  bool _loadingMore = false;
  bool _detailLoading = false;
  bool _creating = false;
  bool _finishing = false;
  bool _retrying = false;
  String? _errorMessage;
  String? _syncMessage;
  List<Game> _games = const [];
  Game? _selected;
  Game? _active;
  int _page = 1;
  int _total = 0;
  Future<Game?>? _createInFlight;

  final Map<int, _TrackedMove> _syncByPly = {};
  GameResult? _pendingFinishResult;
  String? _pendingFinishFen;

  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  bool get detailLoading => _detailLoading;
  bool get creating => _creating;
  bool get retrying => _retrying;
  String? get errorMessage => _errorMessage;
  String? get syncMessage => _syncMessage;
  List<Game> get games => _games;
  Game? get selected => _selected;
  Game? get active => _active;
  int get page => _page;
  int get total => _total;
  bool get hasMore => _games.length < _total;
  bool get hasActiveSession => _active != null;
  bool get canPersist => _auth.isAuthenticated;
  bool get hasFailedSync =>
      _syncByPly.values.any((item) => item.status == MoveSyncStatus.failed);
  bool get isSyncing => _syncByPly.values.any(
        (item) =>
            item.status == MoveSyncStatus.pending ||
            item.status == MoveSyncStatus.syncing,
      );

  MoveSyncStatus? syncStatusForPly(int ply) => _syncByPly[ply]?.status;

  String get syncStatusLabel {
    if (hasFailedSync) {
      return 'Hay jugadas sin sincronizar.';
    }
    if (isSyncing) {
      return 'Sincronizando jugadas...';
    }
    if (_syncByPly.values.any((item) => item.status == MoveSyncStatus.synced)) {
      return 'Jugadas sincronizadas.';
    }
    return 'Sin jugadas pendientes.';
  }

  List<Game> get activeGames =>
      _games.where((game) => game.status == GameStatus.active).toList();

  List<Game> get finishedGames =>
      _games.where((game) => game.status == GameStatus.finished).toList();

  List<Game> get abandonedGames =>
      _games.where((game) => game.status == GameStatus.abandoned).toList();

  void _onAuthChanged() {
    if (_auth.isAuthenticated) return;
    clearPrivateState();
  }

  /// Limpia datos privados locales. No borra partidas en el servidor.
  void clearPrivateState() {
    _loading = false;
    _loadingMore = false;
    _detailLoading = false;
    _creating = false;
    _finishing = false;
    _retrying = false;
    _errorMessage = null;
    _syncMessage = null;
    _games = const [];
    _selected = null;
    _active = null;
    _page = 1;
    _total = 0;
    _createInFlight = null;
    _syncByPly.clear();
    _pendingFinishResult = null;
    _pendingFinishFen = null;
    notifyListeners();
  }

  void clearSession() {
    _active = null;
    _creating = false;
    _finishing = false;
    _retrying = false;
    _syncMessage = null;
    _syncByPly.clear();
    _pendingFinishResult = null;
    _pendingFinishFen = null;
    notifyListeners();
  }

  void attachExisting(Game game) {
    if (!_auth.isAuthenticated) return;
    _active = game;
    _creating = false;
    _finishing = game.status != GameStatus.active;
    _syncMessage = null;
    _syncByPly.clear();
    _pendingFinishResult = null;
    _pendingFinishFen = null;
    notifyListeners();
  }

  Future<Game?> createGame({
    required PieceColor playerColor,
    required DifficultyLevel difficulty,
    required String initialFen,
  }) async {
    if (!_auth.isAuthenticated) return null;
    if (_createInFlight != null) {
      return _createInFlight;
    }
    final future = _createGame(
      playerColor: playerColor,
      difficulty: difficulty,
      initialFen: initialFen,
    );
    _createInFlight = future;
    try {
      return await future;
    } finally {
      if (identical(_createInFlight, future)) {
        _createInFlight = null;
      }
    }
  }

  Future<Game?> _createGame({
    required PieceColor playerColor,
    required DifficultyLevel difficulty,
    required String initialFen,
  }) async {
    _creating = true;
    _syncMessage = null;
    _syncByPly.clear();
    _pendingFinishResult = null;
    _pendingFinishFen = null;
    _finishing = false;
    notifyListeners();
    try {
      _active = await _service.createGame(
        playerColor: playerColor,
        difficulty: difficulty,
        initialFen: initialFen,
      );
      return _active;
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        _syncMessage = null;
        return null;
      }
      _syncMessage = 'No se pudo guardar la partida. Comprueba tu conexión.';
      return null;
    } catch (_) {
      _syncMessage = 'No se pudo guardar la partida. Comprueba tu conexión.';
      return null;
    } finally {
      _creating = false;
      notifyListeners();
      await _flushPendingMoves();
      await _flushPendingFinish();
    }
  }

  Future<void> saveMove(SaveMoveInput move) async {
    if (!_auth.isAuthenticated) return;
    final current = _syncByPly[move.ply];
    if (current?.status == MoveSyncStatus.synced ||
        current?.status == MoveSyncStatus.syncing) {
      return;
    }
    _syncByPly[move.ply] = _TrackedMove(move, MoveSyncStatus.pending);
    if (_active == null || _creating) {
      notifyListeners();
      return;
    }
    await _sendMove(move);
  }

  Future<void> retrySync() async {
    if (!_auth.isAuthenticated || _retrying) return;
    _retrying = true;
    _syncMessage = null;
    notifyListeners();
    try {
      final failed = _syncByPly.values
          .where((item) => item.status == MoveSyncStatus.failed)
          .map((item) => item.input)
          .toList()
        ..sort((a, b) => a.ply.compareTo(b.ply));
      for (final move in failed) {
        await _sendMove(move);
      }
      if (_pendingFinishResult != null && _pendingFinishFen != null) {
        _finishing = false;
        await _flushPendingFinish();
      }
    } finally {
      _retrying = false;
      notifyListeners();
    }
  }

  Future<void> _sendMove(SaveMoveInput move) async {
    if (_active == null) {
      _syncByPly[move.ply] = _TrackedMove(move, MoveSyncStatus.pending);
      notifyListeners();
      return;
    }
    _syncByPly[move.ply] = _TrackedMove(move, MoveSyncStatus.syncing);
    notifyListeners();
    try {
      _active = await _service.saveMove(_active!.id, move);
      _syncByPly[move.ply] = _TrackedMove(move, MoveSyncStatus.synced);
      if (!hasFailedSync) {
        _syncMessage = null;
      }
    } on ApiException catch (error) {
      if (error.statusCode == 409) {
        _syncByPly[move.ply] = _TrackedMove(move, MoveSyncStatus.synced);
        if (!hasFailedSync) {
          _syncMessage = null;
        }
        notifyListeners();
        return;
      }
      _syncByPly[move.ply] = _TrackedMove(move, MoveSyncStatus.failed);
      if (error.statusCode == 401) {
        _syncMessage = 'No se pudo sincronizar la jugada.';
      } else if (error.statusCode == null) {
        _syncMessage = 'No se pudo guardar la jugada. Comprueba tu conexión.';
      } else {
        _syncMessage = 'No se pudo sincronizar la jugada.';
      }
    } catch (_) {
      _syncByPly[move.ply] = _TrackedMove(move, MoveSyncStatus.failed);
      _syncMessage = 'No se pudo guardar la jugada. Comprueba tu conexión.';
    }
    notifyListeners();
  }

  Future<void> finishGame({
    required GameResult result,
    required String finalFen,
  }) async {
    if (!_auth.isAuthenticated) return;
    _pendingFinishResult = result;
    _pendingFinishFen = finalFen;
    if (_active == null || _creating) {
      return;
    }
    if (_finishing) return;
    if (_active!.status != GameStatus.active) return;
    _finishing = true;
    try {
      _active = await _service.finishGame(
        gameId: _active!.id,
        result: result,
        finalFen: finalFen,
      );
      _pendingFinishResult = null;
      _pendingFinishFen = null;
      if (!hasFailedSync) {
        _syncMessage = null;
      }
    } on ApiException catch (error) {
      if (error.statusCode == 409) {
        _pendingFinishResult = null;
        _pendingFinishFen = null;
        _syncMessage = null;
      } else if (error.statusCode != 401) {
        _syncMessage = 'No se pudo sincronizar la jugada.';
        _finishing = false;
      } else {
        _finishing = false;
      }
    } catch (_) {
      _syncMessage = 'No se pudo guardar la jugada. Comprueba tu conexión.';
      _finishing = false;
    }
    notifyListeners();
  }

  Future<bool> abandonGame() async {
    if (!_auth.isAuthenticated || _active == null) return false;
    if (_active!.status != GameStatus.active) return false;
    try {
      _active = await _service.abandonGame(_active!.id);
      _syncMessage = null;
      notifyListeners();
      return true;
    } on ApiException catch (error) {
      if (error.statusCode == 409) {
        notifyListeners();
        return true;
      }
      if (error.statusCode != 401) {
        _syncMessage = 'No se pudo sincronizar la jugada.';
        notifyListeners();
      }
      return false;
    } catch (_) {
      _syncMessage = 'No se pudo guardar la jugada. Comprueba tu conexión.';
      notifyListeners();
      return false;
    }
  }

  Future<void> loadGames() async {
    if (!_auth.isAuthenticated) {
      _games = const [];
      _total = 0;
      _page = 1;
      _errorMessage = null;
      notifyListeners();
      return;
    }
    _loading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final page = await _service.listGames(page: 1, limit: pageSize);
      _games = page.games;
      _page = page.page;
      _total = page.total;
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        _games = const [];
        _total = 0;
      } else {
        _errorMessage = 'No se pudieron cargar tus partidas.';
      }
    } catch (_) {
      _errorMessage = 'No se pudieron cargar tus partidas.';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreGames() async {
    if (!_auth.isAuthenticated || _loading || _loadingMore || !hasMore) {
      return;
    }
    _loadingMore = true;
    notifyListeners();
    try {
      final nextPage = _page + 1;
      final page = await _service.listGames(page: nextPage, limit: pageSize);
      final seen = _games.map((game) => game.id).toSet();
      final extra = page.games.where((game) => !seen.contains(game.id));
      _games = [..._games, ...extra];
      _page = page.page;
      _total = page.total;
    } on ApiException catch (error) {
      if (error.statusCode != 401) {
        _errorMessage = 'No se pudieron cargar tus partidas.';
      }
    } catch (_) {
      _errorMessage = 'No se pudieron cargar tus partidas.';
    } finally {
      _loadingMore = false;
      notifyListeners();
    }
  }

  Future<Game?> loadGame(String id) async {
    if (!_auth.isAuthenticated) return null;
    _detailLoading = true;
    _errorMessage = null;
    _selected = null;
    notifyListeners();
    try {
      _selected = await _service.getGame(id);
      return _selected;
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        return null;
      }
      if (error.statusCode == 404) {
        _errorMessage = 'No se encontró la partida.';
      } else {
        _errorMessage = 'No se pudo cargar la partida.';
      }
      return null;
    } catch (_) {
      _errorMessage = 'No se pudo cargar la partida.';
      return null;
    } finally {
      _detailLoading = false;
      notifyListeners();
    }
  }

  Future<void> _flushPendingMoves() async {
    final pending = _syncByPly.values
        .where((item) => item.status == MoveSyncStatus.pending)
        .map((item) => item.input)
        .toList()
      ..sort((a, b) => a.ply.compareTo(b.ply));
    for (final move in pending) {
      await _sendMove(move);
    }
  }

  Future<void> _flushPendingFinish() async {
    final result = _pendingFinishResult;
    final fen = _pendingFinishFen;
    if (result == null || fen == null) return;
    await finishGame(result: result, finalFen: fen);
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}
