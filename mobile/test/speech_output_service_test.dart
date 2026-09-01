import 'package:ajedrez_inclusivo/features/voice/services/fake_speech_output_service.dart';
import 'package:ajedrez_inclusivo/features/voice/services/speech_output_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FakeSpeechOutputService', () {
    test('inicialización', () async {
      final tts = FakeSpeechOutputService();
      await tts.initialize();
      expect(tts.isInitialized, isTrue);
      expect(tts.languageId, 'es-ES');
    });

    test('hablar un mensaje', () async {
      final tts = FakeSpeechOutputService();
      await tts.initialize();
      await tts.speak('Movimiento realizado. Peón de e2 a e4.');
      expect(tts.spoken, ['Movimiento realizado. Peón de e2 a e4.']);
      expect(tts.lastSpoken, 'Movimiento realizado. Peón de e2 a e4.');
      expect(tts.isSpeaking, isFalse);
    });

    test('detener', () async {
      final tts = FakeSpeechOutputService();
      await tts.initialize();
      tts.holdSpeech = true;
      final pending = tts.speak('Es tu turno.', priority: SpeechPriority.low);
      await Future<void>.delayed(Duration.zero);
      expect(tts.isSpeaking, isTrue);
      await tts.stop();
      await pending;
      expect(tts.stopCount, greaterThan(0));
      expect(tts.spoken, isEmpty);
      expect(tts.isSpeaking, isFalse);
    });

    test('cola reproduce en orden', () async {
      final tts = FakeSpeechOutputService();
      await tts.initialize();
      await tts.speak('Movimiento realizado.', priority: SpeechPriority.medium);
      await tts.speak('La computadora está pensando.', priority: SpeechPriority.low);
      expect(tts.spoken, [
        'Movimiento realizado.',
        'La computadora está pensando.',
      ]);
    });

    test('prioridad alta interrumpe un mensaje bajo', () async {
      final tts = FakeSpeechOutputService();
      await tts.initialize();
      tts.holdSpeech = true;
      final first = tts.speak('Es tu turno.', priority: SpeechPriority.low);
      await Future<void>.delayed(Duration.zero);
      expect(tts.isSpeaking, isTrue);

      tts.holdSpeech = false;
      await tts.speak('Jaque mate. Has ganado.', priority: SpeechPriority.high);
      await first;

      expect(tts.spoken, ['Jaque mate. Has ganado.']);
      expect(tts.spokenPriorities.single, SpeechPriority.high);
    });

    test('prioridad alta no corta un mensaje medio', () async {
      final tts = FakeSpeechOutputService();
      await tts.initialize();
      tts.holdSpeech = true;
      final first = tts.speak(
        'Movimiento realizado. Peón de e2 a e4.',
        priority: SpeechPriority.medium,
      );
      await Future<void>.delayed(Duration.zero);

      final second = tts.speak(
        'Jaque mate. Has ganado.',
        priority: SpeechPriority.high,
      );
      tts.holdSpeech = false;
      tts.completeHold();
      await first;
      await second;

      expect(tts.spoken, [
        'Movimiento realizado. Peón de e2 a e4.',
        'Jaque mate. Has ganado.',
      ]);
    });

    test('repetir último mensaje', () async {
      final tts = FakeSpeechOutputService();
      await tts.initialize();
      await tts.speak('La computadora mueve caballo de g8 a f6. Es tu turno.');
      await tts.repeatLast();
      expect(tts.spoken, [
        'La computadora mueve caballo de g8 a f6. Es tu turno.',
        'La computadora mueve caballo de g8 a f6. Es tu turno.',
      ]);
    });

    test('velocidad', () async {
      final tts = FakeSpeechOutputService();
      await tts.initialize();
      await tts.setSpeedRate(0.3);
      expect(tts.rate, 0.3);
    });

    test('volumen', () async {
      final tts = FakeSpeechOutputService();
      await tts.setVolume(40);
      expect(tts.volume, 40);
    });

    test('desactivar voz no habla', () async {
      final tts = FakeSpeechOutputService();
      await tts.initialize();
      tts.setEnabled(false);
      await tts.speak('Movimiento realizado.');
      expect(tts.spoken, isEmpty);
    });

    test('ignora el mismo mensaje dos veces seguidas', () async {
      final tts = FakeSpeechOutputService();
      await tts.initialize();
      await tts.speak('Es tu turno.');
      await tts.speak('Es tu turno.');
      expect(tts.spoken, ['Es tu turno.']);
    });

    test('pausar está soportado', () async {
      final tts = FakeSpeechOutputService();
      await tts.pause();
      expect(tts.pauseCount, 1);
    });
  });
}
