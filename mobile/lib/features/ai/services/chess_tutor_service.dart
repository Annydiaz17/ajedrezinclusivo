import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../../../models/chess_tutor_context.dart';

const String coachUnavailableMessage =
    'El entrenador no está disponible en este momento.';
const String coachTimeoutMessage =
    'El entrenador tardó demasiado. Espera unos segundos e inténtalo de nuevo.';

/// Llama al backend Express. Flutter no habla con Gemini ni conoce la API key.
class ChessTutorService extends ChangeNotifier {
  ChessTutorService({
    ApiClient? client,
    this.timeout = const Duration(seconds: 50),
    Future<String> Function(ChessTutorContext context)? send,
  })  : _client = client ?? (send == null ? ApiClient() : null),
        _send = send,
        _ownsClient = client == null && send == null;

  static const int maxQuestionLength = 500;

  final ApiClient? _client;
  final Duration timeout;
  final Future<String> Function(ChessTutorContext context)? _send;
  final bool _ownsClient;

  bool _loading = false;
  bool _disposed = false;
  String? _answer;
  String? _errorMessage;

  bool get isLoading => _loading;
  String? get answer => _answer;
  String? get errorMessage => _errorMessage;

  Future<void> ask(ChessTutorContext context) async {
    if (_disposed || _loading) {
      return;
    }

    final question = context.question.trim();
    if (question.isEmpty) {
      _answer = null;
      _errorMessage = 'Escribe una pregunta para el entrenador.';
      notifyListeners();
      return;
    }
    if (question.length > maxQuestionLength) {
      _answer = null;
      _errorMessage = 'La pregunta es demasiado larga.';
      notifyListeners();
      return;
    }

    _loading = true;
    _answer = null;
    _errorMessage = null;
    notifyListeners();

    try {
      final payload = ChessTutorContext(
        question: question,
        fen: context.fen,
        userColor: context.userColor,
        difficulty: context.difficulty,
        lastMove: context.lastMove,
        history: context.history,
        gameStatus: context.gameStatus,
        engineFacts: context.engineFacts,
      );
      final text = await (_send ?? _postToBackend)(payload).timeout(timeout);
      final trimmed = text.trim();
      if (trimmed.isEmpty) {
        _errorMessage = coachUnavailableMessage;
      } else {
        _answer = trimmed;
      }
    } on TimeoutException {
      _errorMessage = coachTimeoutMessage;
    } on ApiException catch (error) {
      _errorMessage = _friendlyApiMessage(error);
    } catch (_) {
      _errorMessage = coachUnavailableMessage;
    } finally {
      _loading = false;
      if (!_disposed) {
        notifyListeners();
      }
    }
  }

  Future<String> _postToBackend(ChessTutorContext context) async {
    final client = _client;
    if (client == null) {
      throw StateError('ApiClient no está disponible.');
    }
    final json = await client.postJson(
      '/api/ai/chess/coach',
      context.toJson(),
      timeout: timeout,
    );
    final answer = json['answer'];
    if (answer is String) {
      return answer;
    }
    return '';
  }

  String _friendlyApiMessage(ApiException error) {
    final body = error.body;
    if (body is Map && body['message'] is String) {
      final message = (body['message'] as String).trim();
      if (message.isNotEmpty) {
        return message;
      }
    }
    if (error.message.trim().isNotEmpty &&
        !error.message.contains('AIza') &&
        !error.message.toLowerCase().contains('api key')) {
      if (error.statusCode == 400) {
        return error.message;
      }
    }
    return coachUnavailableMessage;
  }

  void clear() {
    _answer = null;
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    if (_ownsClient) {
      _client?.close();
    }
    super.dispose();
  }
}
