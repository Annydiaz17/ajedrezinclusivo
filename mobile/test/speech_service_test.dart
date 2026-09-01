import 'package:ajedrez_inclusivo/features/voice/services/fake_speech_service.dart';
import 'package:ajedrez_inclusivo/features/voice/services/speech_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FakeSpeechService', () {
    test('inicialización correcta', () async {
      final speech = FakeSpeechService();
      expect(speech.status, SpeechServiceStatus.idle);
      final ok = await speech.initialize();
      expect(ok, isTrue);
      expect(speech.isAvailable, isTrue);
      expect(speech.status, SpeechServiceStatus.idle);
    });

    test('inicialización fallida', () async {
      final speech = FakeSpeechService(initializeSucceeds: false);
      expect(await speech.initialize(), isFalse);
      expect(speech.status, SpeechServiceStatus.error);
    });

    test('comenzar escucha', () async {
      final speech = FakeSpeechService();
      final outcome = await speech.startListening();
      expect(outcome, SpeechStartOutcome.started);
      expect(speech.isListening, isTrue);
      expect(speech.status, SpeechServiceStatus.listening);
    });

    test('resultado parcial no se entrega como final', () async {
      final speech = FakeSpeechService();
      String? partial;
      String? finalText;
      speech.onPartialResult = (text) => partial = text;
      speech.onFinalResult = (text, {confidence}) => finalText = text;

      await speech.startListening();
      speech.emitPartial('mueve el peón');

      expect(partial, 'mueve el peón');
      expect(finalText, isNull);
      expect(speech.isListening, isTrue);
    });

    test('resultado final', () async {
      final speech = FakeSpeechService();
      String? finalText;
      double? capturedConfidence;
      speech.onFinalResult = (text, {confidence}) {
        finalText = text;
        capturedConfidence = confidence;
      };

      await speech.startListening();
      speech.emitFinal('peón de e2 a e4', confidence: 0.9);

      expect(finalText, 'peón de e2 a e4');
      expect(capturedConfidence, 0.9);
      expect(speech.status, SpeechServiceStatus.idle);
    });

    test('detener escucha', () async {
      final speech = FakeSpeechService();
      await speech.startListening();
      await speech.stopListening();
      expect(speech.status, SpeechServiceStatus.processing);
    });

    test('cancelar escucha', () async {
      final speech = FakeSpeechService();
      var finals = 0;
      speech.onFinalResult = (text, {confidence}) => finals++;
      await speech.startListening();
      speech.emitPartial('hola');
      await speech.cancelListening();
      expect(speech.status, SpeechServiceStatus.idle);
      expect(finals, 0);
    });

    test('error', () async {
      final speech = FakeSpeechService();
      SpeechServiceError? captured;
      speech.onError = (error) => captured = error;
      await speech.startListening();
      speech.emitError(
        const SpeechServiceError(code: 'error_audio', message: 'audio'),
      );
      expect(speech.status, SpeechServiceStatus.error);
      expect(captured!.isAudio, isTrue);
    });

    test('no disponible', () async {
      final speech = FakeSpeechService(available: false);
      final outcome = await speech.startListening();
      expect(outcome, SpeechStartOutcome.unavailable);
      expect(speech.status, SpeechServiceStatus.unavailable);
    });

    test('permiso rechazado', () async {
      final speech = FakeSpeechService(permissionGranted: false);
      final outcome = await speech.startListening();
      expect(outcome, SpeechStartOutcome.permissionDenied);
    });
  });
}

/// Pruebas que requieren Android/iOS real (no se ejecutan en `flutter test`):
///
/// 1. Permitir micrófono.
/// 2. Pulsar Hablar movimiento.
/// 3. Decir "peón de e2 a e4".
/// 4. Comprobar reconocimiento.
/// 5. Confirmar si `confirmMoves` está activo.
/// 6. Comprobar movimiento.
/// 7. Comprobar respuesta de Stockfish.
/// 8. Probar una frase inválida.
/// 9. Probar movimiento ilegal.
/// 10. Probar cuando no es turno del usuario.
