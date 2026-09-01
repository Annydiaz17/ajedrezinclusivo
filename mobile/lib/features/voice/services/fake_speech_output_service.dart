import 'dart:async';

import 'queued_speech_output_service.dart';
import 'speech_output_service.dart';

/// Doble de prueba. No usa el motor TTS nativo.
class FakeSpeechOutputService extends QueuedSpeechOutputService {
  FakeSpeechOutputService({this.initializeSucceeds = true});

  bool initializeSucceeds;
  bool holdSpeech = false;
  final List<String> spoken = <String>[];
  final List<SpeechPriority> spokenPriorities = <SpeechPriority>[];
  Completer<void>? _hold;

  String? _languageId = 'es-ES';
  String? _languageFallbackMessage;
  bool _initialized = false;
  int stopCount = 0;
  int pauseCount = 0;
  int _speakToken = 0;

  @override
  String? get languageId => _languageId;

  @override
  String? get languageFallbackMessage => _languageFallbackMessage;

  void setLanguageFallback(String? message, {String? languageId}) {
    _languageFallbackMessage = message;
    _languageId = languageId;
  }

  void completeHold() {
    _hold?.complete();
    _hold = null;
  }

  @override
  Future<void> initialize() async {
    if (!initializeSucceeds) {
      throw StateError('Fake TTS failed to initialize');
    }
    _initialized = true;
  }

  bool get isInitialized => _initialized;

  @override
  Future<void> engineSpeak(String text, SpeechPriority priority) async {
    final token = ++_speakToken;
    if (holdSpeech) {
      _hold = Completer<void>();
      await _hold!.future;
    }
    if (token != _speakToken) return;
    spoken.add(text);
    spokenPriorities.add(priority);
  }

  @override
  Future<void> engineStop() async {
    stopCount++;
    _speakToken++;
    completeHold();
  }

  @override
  Future<void> enginePause() async {
    pauseCount++;
  }

  @override
  Future<void> engineSetRate(double rate) async {}

  @override
  Future<void> engineSetVolume(double volume) async {}

  @override
  Future<void> engineSetPitch(double pitch) async {}
}
