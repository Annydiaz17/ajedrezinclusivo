enum SpeechPriority implements Comparable<SpeechPriority> {
  low,
  medium,
  high;

  @override
  int compareTo(SpeechPriority other) => index.compareTo(other.index);

  bool get isHigh => this == SpeechPriority.high;
}

class SpeechUtterance {
  const SpeechUtterance({
    required this.text,
    this.priority = SpeechPriority.medium,
  });

  final String text;
  final SpeechPriority priority;
}

/// Capa de Text-to-Speech. La UI no habla con la librería nativa.
abstract class SpeechOutputService {
  bool get isSpeaking;
  bool get isEnabled;
  String? get lastSpoken;
  String? get languageId;
  String? get languageFallbackMessage;
  int get queuedCount;

  Future<void> initialize();

  Future<void> speak(
    String text, {
    SpeechPriority priority = SpeechPriority.medium,
  });

  Future<void> stop();

  Future<void> pause();

  Future<void> repeatLast();

  void setEnabled(bool enabled);

  Future<void> setSpeedRate(double rate);

  Future<void> setVolume(int volume);

  Future<void> setPitch(double pitch);

  void dispose();
}
