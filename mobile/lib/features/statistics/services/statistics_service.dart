import '../../../core/network/api_client.dart';
import '../models/game_statistics.dart';

/// HTTP de estadísticas contra Express. Reutiliza ApiClient.
class StatisticsService {
  StatisticsService(this._client);

  final ApiClient _client;

  Future<GameStatistics> getStatistics() async {
    final json = await _client.getJson(
      '/api/games/statistics',
      handleUnauthorized: false,
    );
    final raw = json['statistics'];
    if (raw is! Map) {
      throw ApiException('La respuesta de estadísticas no es válida.');
    }
    return GameStatistics.fromJson(Map<String, dynamic>.from(raw));
  }
}
