import '../../../core/network/api_client.dart';
import '../../../models/chess_piece.dart';
import '../../../models/game_play_state.dart';
import '../../../models/game_setup.dart';
import '../models/game.dart';

class SaveMoveInput {
  const SaveMoveInput({
    required this.ply,
    required this.moveNumber,
    required this.color,
    required this.from,
    required this.to,
    required this.san,
    required this.uci,
    required this.fenAfter,
    this.promotion,
    this.isCheck,
    this.isCheckmate,
  });

  final int ply;
  final int moveNumber;
  final PieceColor color;
  final String from;
  final String to;
  final String san;
  final String uci;
  final String fenAfter;
  final String? promotion;
  final bool? isCheck;
  final bool? isCheckmate;

  factory SaveMoveInput.fromLastMove({
    required LastMoveInfo move,
    required int ply,
    required String fenAfter,
    required GamePlayStatus status,
  }) {
    final promo = move.promotion?.engineCode;
    return SaveMoveInput(
      ply: ply,
      moveNumber: (ply + 1) ~/ 2,
      color: move.color,
      from: move.from,
      to: move.to,
      san: move.san ?? '',
      uci: '${move.from}${move.to}${promo ?? ''}',
      fenAfter: fenAfter,
      promotion: promo,
      isCheck: status == GamePlayStatus.check ||
          status == GamePlayStatus.checkmate,
      isCheckmate: status == GamePlayStatus.checkmate,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ply': ply,
      'moveNumber': moveNumber,
      'color': playerColorToApi(color),
      'from': from,
      'to': to,
      'san': san,
      'uci': uci,
      'fenAfter': fenAfter,
      if (promotion != null) 'promotion': promotion,
      if (isCheck != null) 'isCheck': isCheck,
      if (isCheckmate != null) 'isCheckmate': isCheckmate,
    };
  }
}

class GameListPage {
  const GameListPage({
    required this.games,
    required this.page,
    required this.limit,
    required this.total,
  });

  final List<Game> games;
  final int page;
  final int limit;
  final int total;
}

/// HTTP de partidas contra Express. Sin Stockfish ni UI.
class GameService {
  GameService(this._client);

  final ApiClient _client;

  Future<Game> createGame({
    required PieceColor playerColor,
    required DifficultyLevel difficulty,
    required String initialFen,
  }) async {
    final json = await _client.postJson('/api/games', {
      'playerColor': playerColorToApi(playerColor),
      'difficulty': difficultyToApi(difficulty),
      'initialFen': initialFen,
    });
    return _unwrapGame(json);
  }

  Future<GameListPage> listGames({int page = 1, int limit = 20}) async {
    final json = await _client.getJson('/api/games?page=$page&limit=$limit');
    final raw = json['games'];
    return GameListPage(
      games: raw is List
          ? raw
              .whereType<Map<dynamic, dynamic>>()
              .map((item) => Game.fromJson(Map<String, dynamic>.from(item)))
              .toList(growable: false)
          : const [],
      page: (json['page'] as num?)?.toInt() ?? page,
      limit: (json['limit'] as num?)?.toInt() ?? limit,
      total: (json['total'] as num?)?.toInt() ?? 0,
    );
  }

  Future<Game> getGame(String id) async {
    final json = await _client.getJson('/api/games/$id');
    return _unwrapGame(json);
  }

  Future<Game> saveMove(String gameId, SaveMoveInput move) async {
    final json = await _client.postJson('/api/games/$gameId/moves', move.toJson());
    return _unwrapGame(json);
  }

  Future<Game> finishGame({
    required String gameId,
    required GameResult result,
    required String finalFen,
  }) async {
    final json = await _client.postJson('/api/games/$gameId/finish', {
      'result': gameResultToApi(result),
      'finalFen': finalFen,
    });
    return _unwrapGame(json);
  }

  Future<Game> abandonGame(String gameId) async {
    final json = await _client.postJson('/api/games/$gameId/abandon', {});
    return _unwrapGame(json);
  }

  Game _unwrapGame(Map<String, dynamic> json) {
    final game = json['game'];
    if (game is! Map) {
      throw ApiException('La respuesta de partida no es válida.');
    }
    return Game.fromJson(Map<String, dynamic>.from(game));
  }
}
