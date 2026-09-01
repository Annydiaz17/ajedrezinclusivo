import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../../auth/services/auth_controller.dart';
import '../models/game_statistics.dart';
import '../statistics_messages.dart';
import 'statistics_service.dart';

enum StatisticsViewState { idle, loading, loaded, error }

/// Estado de estadísticas remotas. No mezcla Auth, partidas ni aprendizaje.
class StatisticsController extends ChangeNotifier {
  StatisticsController({
    required this._service,
    required this._auth,
  }) {
    _auth.addListener(_onAuthChanged);
  }

  final StatisticsService _service;
  final AuthController _auth;

  StatisticsViewState _state = StatisticsViewState.idle;
  GameStatistics? _statistics;
  String? _errorMessage;

  StatisticsViewState get state => _state;
  GameStatistics? get statistics => _statistics;
  String? get errorMessage => _errorMessage;
  bool get loading => _state == StatisticsViewState.loading;
  bool get hasError => _state == StatisticsViewState.error;
  bool get isEmpty =>
      _state == StatisticsViewState.loaded &&
      (_statistics == null || _statistics!.isEmpty);
  bool get canLoad => _auth.isAuthenticated;

  void _onAuthChanged() {
    if (!_auth.isAuthenticated) {
      _state = StatisticsViewState.idle;
      _statistics = null;
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> load() async {
    if (!_auth.isAuthenticated) {
      _state = StatisticsViewState.error;
      _errorMessage = StatisticsMessages.requiresAccount;
      notifyListeners();
      return;
    }
    _state = StatisticsViewState.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      _statistics = await _service.getStatistics();
      _state = StatisticsViewState.loaded;
    } on ApiException catch (error) {
      _state = StatisticsViewState.error;
      _errorMessage = error.statusCode == 401
          ? StatisticsMessages.requiresAccount
          : StatisticsMessages.loadError;
    } catch (_) {
      _state = StatisticsViewState.error;
      _errorMessage = StatisticsMessages.loadError;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuthChanged);
    super.dispose();
  }
}
