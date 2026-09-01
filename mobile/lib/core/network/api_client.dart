import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.body});

  final String message;
  final int? statusCode;
  final Object? body;

  @override
  String toString() => 'ApiException($statusCode): $message';
}

/// Capa HTTP centralizada hacia el backend.
class ApiClient {
  ApiClient({
    http.Client? client,
    String? baseUrl,
    this.onUnauthorized,
    Duration? requestTimeout,
  })  : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? ApiConfig.baseUrl,
        _requestTimeout = requestTimeout ?? defaultTimeout;

  /// Evita que la UI se quede en «Comprobando sesión» si el host no responde
  /// (p. ej. `10.0.2.2` en un teléfono físico).
  static const Duration defaultTimeout = Duration(seconds: 8);

  final http.Client _client;
  final String _baseUrl;
  final Duration _requestTimeout;
  String? authToken;
  void Function()? onUnauthorized;

  Map<String, String> _headers({bool json = false}) {
    return {
      'Accept': 'application/json',
      if (json) 'Content-Type': 'application/json',
      if (authToken != null && authToken!.isNotEmpty)
        'Authorization': 'Bearer $authToken',
    };
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    Duration? timeout,
    bool handleUnauthorized = true,
  }) async {
    return _parseJsonResponse(
      () => _client
          .get(
            Uri.parse('$_baseUrl${_normalizePath(path)}'),
            headers: _headers(),
          )
          .timeout(timeout ?? _requestTimeout),
      handleUnauthorized: handleUnauthorized,
    );
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body, {
    Duration? timeout,
    bool handleUnauthorized = true,
  }) async {
    return _parseJsonResponse(
      () => _client
          .post(
            Uri.parse('$_baseUrl${_normalizePath(path)}'),
            headers: _headers(json: true),
            body: jsonEncode(body),
          )
          .timeout(timeout ?? _requestTimeout),
      handleUnauthorized: handleUnauthorized,
    );
  }

  Future<Map<String, dynamic>> putJson(
    String path,
    Map<String, dynamic> body, {
    Duration? timeout,
    bool handleUnauthorized = true,
  }) async {
    return _parseJsonResponse(
      () => _client
          .put(
            Uri.parse('$_baseUrl${_normalizePath(path)}'),
            headers: _headers(json: true),
            body: jsonEncode(body),
          )
          .timeout(timeout ?? _requestTimeout),
      handleUnauthorized: handleUnauthorized,
    );
  }

  Future<HealthResponse> getHealth() async {
    final json = await getJson('/api/health');
    return HealthResponse.fromJson(json);
  }

  Future<Map<String, dynamic>> _parseJsonResponse(
    Future<http.Response> Function() send, {
    bool handleUnauthorized = true,
  }) async {
    late final http.Response response;
    try {
      response = await send();
    } on TimeoutException {
      throw ApiException('No se pudo conectar con el servidor.');
    } on Exception catch (error) {
      throw ApiException('No se pudo conectar con el servidor: $error');
    }

    final decoded = _decodeBody(response);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode == 401 && handleUnauthorized) {
        authToken = null;
        onUnauthorized?.call();
      }
      throw ApiException(
        _messageFromBody(decoded) ??
            'La solicitud falló con estado ${response.statusCode}',
        statusCode: response.statusCode,
        body: decoded,
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw ApiException(
        'Respuesta JSON inesperada',
        statusCode: response.statusCode,
        body: decoded,
      );
    }

    return decoded;
  }

  String? _messageFromBody(Object? decoded) {
    if (decoded is Map && decoded['message'] is String) {
      final message = (decoded['message'] as String).trim();
      if (message.isNotEmpty) {
        return message;
      }
    }
    return null;
  }

  Object? _decodeBody(http.Response response) {
    if (response.body.isEmpty) {
      return null;
    }

    try {
      return jsonDecode(response.body);
    } on FormatException {
      return response.body;
    }
  }

  String _normalizePath(String path) {
    if (path.startsWith('/')) {
      return path;
    }
    return '/$path';
  }

  void close() => _client.close();
}

class HealthResponse {
  const HealthResponse({required this.status, required this.service});

  final String status;
  final String service;

  factory HealthResponse.fromJson(Map<String, dynamic> json) {
    return HealthResponse(
      status: json['status'] as String? ?? '',
      service: json['service'] as String? ?? '',
    );
  }
}
