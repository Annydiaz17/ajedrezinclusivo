import 'package:flutter_tts/flutter_tts.dart';

import 'queued_speech_output_service.dart';
import 'speech_output_service.dart';

/// Implementación real sobre `flutter_tts` 4.2.5.
class DeviceSpeechOutputService extends QueuedSpeechOutputService {
  DeviceSpeechOutputService({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;
  String? _languageId;
  String? _languageFallbackMessage;
  bool _initialized = false;

  @override
  String? get languageId => _languageId;

  @override
  String? get languageFallbackMessage => _languageFallbackMessage;

  @override
  Future<void> initialize() async {
    if (_initialized) return;
    try {
      await _tts.setSharedInstance(true);
    } catch (_) {
      // Solo iOS. En otras plataformas se ignora.
    }
    try {
      await _tts.awaitSpeakCompletion(true);
    } catch (_) {}

    _languageId = await _resolveSpanishLocale();
    if (_languageId != null) {
      await _tts.setLanguage(_languageId!);
    } else {
      _languageFallbackMessage =
          'No se encontró una voz en español. Se usará la voz del sistema.';
    }

    await engineSetRate(rate);
    await engineSetVolume(volume / 100.0);
    await engineSetPitch(pitch);
    _initialized = true;
  }

  @override
  Future<void> engineSpeak(String text, SpeechPriority priority) async {
    await _tts.speak(text);
  }

  @override
  Future<void> engineStop() async {
    await _tts.stop();
  }

  @override
  Future<void> enginePause() async {
    await _tts.pause();
  }

  @override
  Future<void> engineSetRate(double rate) async {
    await _tts.setSpeechRate(rate);
  }

  @override
  Future<void> engineSetVolume(double volume) async {
    await _tts.setVolume(volume);
  }

  @override
  Future<void> engineSetPitch(double pitch) async {
    await _tts.setPitch(pitch);
  }

  @override
  void dispose() {
    // ignore: discarded_futures
    _tts.stop();
    super.dispose();
  }

  Future<String?> _resolveSpanishLocale() async {
    const preferred = [
      'es-ES',
      'es_ES',
      'es-MX',
      'es_MX',
      'es-US',
      'es_US',
      'es-AR',
      'es_AR',
      'es',
    ];
    for (final locale in preferred) {
      if (await _isAvailable(locale)) return locale;
    }
    try {
      final languages = await _tts.getLanguages;
      if (languages is List) {
        for (final language in languages) {
          final id = language.toString();
          if (id.toLowerCase().startsWith('es')) return id;
        }
        if (languages.isNotEmpty) return languages.first.toString();
      }
    } catch (_) {}
    return null;
  }

  Future<bool> _isAvailable(String language) async {
    try {
      final result = await _tts.isLanguageAvailable(language);
      return result == true || result == 1;
    } catch (_) {
      return false;
    }
  }
}
