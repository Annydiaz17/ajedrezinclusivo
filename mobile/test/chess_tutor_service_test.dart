import 'dart:async';
import 'dart:convert';

import 'package:ajedrez_inclusivo/core/network/api_client.dart';
import 'package:ajedrez_inclusivo/features/ai/services/chess_tutor_service.dart';
import 'package:ajedrez_inclusivo/features/chess/services/chess_game_controller.dart';
import 'package:ajedrez_inclusivo/features/games/models/game.dart';
import 'package:ajedrez_inclusivo/models/board_coord.dart';
import 'package:ajedrez_inclusivo/models/chess_tutor_context.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  ChessTutorContext question([String text = '¿Qué es un peón?']) {
    return ChessTutorContext(question: text);
  }

  test('envía la pregunta al backend y guarda la respuesta', () async {
    final client = ApiClient(
      client: MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/ai/chess/coach');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['question'], '¿Qué es un peón?');
        expect(request.headers['content-type'], contains('application/json'));
        return http.Response(
          jsonEncode({'answer': 'Un peón avanza casilla a casilla.'}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
      baseUrl: 'http://localhost:3001',
    );

    final service = ChessTutorService(client: client);
    addTearDown(service.dispose);

    await service.ask(question());

    expect(service.isLoading, isFalse);
    expect(service.answer, 'Un peón avanza casilla a casilla.');
    expect(service.errorMessage, isNull);
  });

  test('rechaza una pregunta vacía sin llamar al backend', () async {
    var called = false;
    final service = ChessTutorService(
      send: (_) async {
        called = true;
        return 'no';
      },
    );
    addTearDown(service.dispose);

    await service.ask(question('   '));

    expect(called, isFalse);
    expect(service.answer, isNull);
    expect(service.errorMessage, 'Escribe una pregunta para el entrenador.');
  });

  test('trata una respuesta vacía como error', () async {
    final service = ChessTutorService(send: (_) async => '   ');
    addTearDown(service.dispose);

    await service.ask(question());

    expect(service.answer, isNull);
    expect(service.errorMessage, coachUnavailableMessage);
  });

  test('muestra el mensaje de error del backend', () async {
    final service = ChessTutorService(
      send: (_) async {
        throw ApiException(
          'Gemini no está configurado.',
          statusCode: 503,
          body: {'message': 'Gemini no está configurado.'},
        );
      },
    );
    addTearDown(service.dispose);

    await service.ask(question());

    expect(service.answer, isNull);
    expect(service.errorMessage, 'Gemini no está configurado.');
  });

  test('timeout muestra que el entrenador tardó demasiado', () async {
    final service = ChessTutorService(
      timeout: const Duration(milliseconds: 40),
      send: (_) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return 'tarde';
      },
    );
    addTearDown(service.dispose);

    await service.ask(question());

    expect(service.answer, isNull);
    expect(service.errorMessage, coachTimeoutMessage);
  });

  test('ignora una segunda pregunta mientras carga', () async {
    final started = Completer<void>();
    final release = Completer<String>();
    var calls = 0;
    final service = ChessTutorService(
      send: (_) {
        calls += 1;
        started.complete();
        return release.future;
      },
    );
    addTearDown(service.dispose);

    final first = service.ask(question('primera'));
    await started.future;
    expect(service.isLoading, isTrue);

    await service.ask(question('segunda'));
    expect(calls, 1);

    release.complete('ok');
    await first;
    expect(service.answer, 'ok');
  });

  test('fromGame incluye hechos del motor y no datos personales', () {
    final game = ChessGameController();
    addTearDown(game.dispose);

    final beforeMove = ChessTutorContext.fromGame(
      question: '¿Puedo mover el caballo de g1 a h3?',
      game: game,
    );
    expect(beforeMove.engineFacts?.candidateMove?.from, 'g1');
    expect(beforeMove.engineFacts?.candidateMove?.to, 'h3');
    expect(beforeMove.engineFacts?.candidateMove?.legal, isTrue);

    final moved = game.tryMove(
      from: BoardCoord.parse('e2'),
      to: BoardCoord.parse('e4'),
    );
    expect(moved.isSuccess, isTrue);

    final context = ChessTutorContext.fromGame(
      question: '¿Por qué fue buena mi jugada?',
      game: game,
    );

    expect(context.fen, isNotEmpty);
    expect(context.userColor, 'white');
    expect(context.lastMove?.from, 'e2');
    expect(context.lastMove?.to, 'e4');
    expect(context.history, contains('e4'));
    expect(context.engineFacts?.lastMoveLegal, isTrue);

    final json = context.toJson();
    expect(json.containsKey('email'), isFalse);
    expect(json.containsKey('name'), isFalse);
    expect(json['question'], contains('jugada'));
  });

  test('fromGame usa el FEN actual y no el inicial', () {
    const currentFen =
        'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq e3 0 1';
    final game = ChessGameController.fromFen(
      currentFen,
      historySan: const ['e4'],
    );
    addTearDown(game.dispose);
    final context = ChessTutorContext.fromGame(
      question: '¿Cómo está la posición?',
      game: game,
    );
    expect(context.fen, currentFen);
    expect(context.fen, isNot(startingFen));
    expect(context.history, ['e4']);
  });
}
