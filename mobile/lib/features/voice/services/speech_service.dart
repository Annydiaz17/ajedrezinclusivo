/// Estados mínimos del reconocimiento de voz.
enum SpeechServiceStatus {
  idle,
  initializing,
  listening,
  processing,
  error,
  unavailable,
}

enum SpeechStartOutcome {
  started,
  permissionDenied,
  unavailable,
  failed,
}

class SpeechServiceError {
  const SpeechServiceError({
    required this.code,
    required this.message,
    this.permanent = false,
  });

  final String code;
  final String message;
  final bool permanent;

  bool get isTimeout =>
      code.contains('timeout') ||
      code.contains('no_match') ||
      code.contains('speech_timeout');

  bool get isPermission =>
      code.contains('permission') || code.contains('insufficient');

  bool get isAudio => code.contains('audio');
}

/// Capa de Speech-to-Text. La UI no habla con la librería externa.
abstract class SpeechService {
  SpeechServiceStatus get status;

  bool get isListening => status == SpeechServiceStatus.listening;

  bool get isAvailable;

  String? get errorMessage;

  void Function(String text)? onPartialResult;

  void Function(String text, {double? confidence})? onFinalResult;

  void Function(SpeechServiceError error)? onError;

  void Function(SpeechServiceStatus status)? onStatusChanged;

  Future<bool> initialize();

  Future<SpeechStartOutcome> startListening();

  Future<void> stopListening();

  Future<void> cancelListening();

  void dispose();
}
