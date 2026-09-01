import 'dart:collection';

import 'speech_output_service.dart';

/// Cola con prioridades. Alta puede interrumpir baja; no corta media/alta.
abstract class QueuedSpeechOutputService implements SpeechOutputService {
  final Queue<SpeechUtterance> _queue = Queue<SpeechUtterance>();
  SpeechUtterance? _current;
  bool _enabled = true;
  bool _busy = false;
  bool _disposed = false;
  String? _lastSpoken;
  int _volume = 80;
  double _rate = 0.5;
  double _pitch = 1.0;
  int _generation = 0;

  @override
  bool get isSpeaking => _current != null;

  @override
  bool get isEnabled => _enabled;

  @override
  String? get lastSpoken => _lastSpoken;

  @override
  int get queuedCount => _queue.length;

  int get volume => _volume;
  double get rate => _rate;
  double get pitch => _pitch;

  Future<void> engineSpeak(String text, SpeechPriority priority);
  Future<void> engineStop();
  Future<void> enginePause();
  Future<void> engineSetRate(double rate);
  Future<void> engineSetVolume(double volume);
  Future<void> engineSetPitch(double pitch);

  @override
  Future<void> speak(
    String text, {
    SpeechPriority priority = SpeechPriority.medium,
  }) async {
    if (_disposed || !_enabled) return;
    final normalized = text.trim();
    if (normalized.isEmpty) return;
    if (_isDuplicate(normalized)) return;

    final utterance = SpeechUtterance(text: normalized, priority: priority);

    if (isSpeaking &&
        priority.isHigh &&
        _current!.priority == SpeechPriority.low) {
      _generation++;
      await engineStop();
      _current = null;
      _busy = false;
      _queue.addFirst(utterance);
      await _pump();
      return;
    }

    _queue.add(utterance);
    await _pump();
  }

  @override
  Future<void> stop() async {
    _generation++;
    _queue.clear();
    _current = null;
    _busy = false;
    await engineStop();
  }

  @override
  Future<void> pause() async {
    await enginePause();
  }

  @override
  Future<void> repeatLast() async {
    if (_disposed || !_enabled) return;
    final text = _lastSpoken;
    if (text == null || text.isEmpty) return;
    await engineStop();
    _generation++;
    _queue.clear();
    _current = SpeechUtterance(text: text, priority: SpeechPriority.medium);
    _busy = true;
    try {
      await engineSpeak(text, SpeechPriority.medium);
    } finally {
      _current = null;
      _busy = false;
    }
    await _pump();
  }

  @override
  void setEnabled(bool enabled) {
    _enabled = enabled;
    if (!enabled) {
      // ignore: discarded_futures
      stop();
    }
  }

  @override
  Future<void> setSpeedRate(double rate) async {
    _rate = rate.clamp(0.0, 1.0);
    await engineSetRate(_rate);
  }

  @override
  Future<void> setVolume(int volume) async {
    _volume = volume.clamp(0, 100);
    await engineSetVolume(_volume / 100.0);
  }

  @override
  Future<void> setPitch(double pitch) async {
    _pitch = pitch.clamp(0.5, 2.0);
    await engineSetPitch(_pitch);
  }

  @override
  void dispose() {
    _disposed = true;
    _queue.clear();
    _current = null;
  }

  bool _isDuplicate(String text) {
    if (_queue.isNotEmpty && _queue.last.text == text) return true;
    if (_current != null && _current!.text == text) return true;
    if (_queue.isEmpty && _current == null && _lastSpoken == text) return true;
    return false;
  }

  Future<void> _pump() async {
    if (_disposed || _busy || !_enabled) return;
    if (_queue.isEmpty) return;
    _busy = true;
    final next = _queue.removeFirst();
    _current = next;
    _lastSpoken = next.text;
    final generation = _generation;
    try {
      await engineSpeak(next.text, next.priority);
    } finally {
      if (generation == _generation) {
        _current = null;
        _busy = false;
      }
    }
    if (generation == _generation) {
      await _pump();
    }
  }
}
