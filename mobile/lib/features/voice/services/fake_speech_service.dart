import 'speech_service.dart';

/// Doble de prueba. No usa micrófono ni canales de plataforma.
class FakeSpeechService implements SpeechService {
  FakeSpeechService({
    this.initializeSucceeds = true,
    this.available = true,
    this.permissionGranted = true,
  });

  bool initializeSucceeds;
  bool available;
  bool permissionGranted;

  SpeechServiceStatus _status = SpeechServiceStatus.idle;
  String? _errorMessage;
  bool _initialized = false;

  @override
  SpeechServiceStatus get status => _status;

  @override
  bool get isListening => _status == SpeechServiceStatus.listening;

  @override
  bool get isAvailable => available && _initialized && initializeSucceeds;

  @override
  String? get errorMessage => _errorMessage;

  @override
  void Function(String text)? onPartialResult;

  @override
  void Function(String text, {double? confidence})? onFinalResult;

  @override
  void Function(SpeechServiceError error)? onError;

  @override
  void Function(SpeechServiceStatus status)? onStatusChanged;

  @override
  Future<bool> initialize() async {
    _status = SpeechServiceStatus.initializing;
    onStatusChanged?.call(_status);
    _initialized = true;
    if (!available) {
      _status = SpeechServiceStatus.unavailable;
      _errorMessage = 'unavailable';
      onStatusChanged?.call(_status);
      return false;
    }
    if (!initializeSucceeds) {
      _status = SpeechServiceStatus.error;
      _errorMessage = permissionGranted ? 'init_failed' : 'permission_denied';
      onStatusChanged?.call(_status);
      return false;
    }
    _status = SpeechServiceStatus.idle;
    onStatusChanged?.call(_status);
    return true;
  }

  @override
  Future<SpeechStartOutcome> startListening() async {
    if (!permissionGranted) {
      _status = SpeechServiceStatus.error;
      _errorMessage = 'permission_denied';
      onStatusChanged?.call(_status);
      return SpeechStartOutcome.permissionDenied;
    }
    if (!_initialized) {
      final ok = await initialize();
      if (!ok) {
        if (!available) return SpeechStartOutcome.unavailable;
        return SpeechStartOutcome.failed;
      }
    }
    if (!available) {
      _status = SpeechServiceStatus.unavailable;
      onStatusChanged?.call(_status);
      return SpeechStartOutcome.unavailable;
    }
    _status = SpeechServiceStatus.listening;
    onStatusChanged?.call(_status);
    return SpeechStartOutcome.started;
  }

  @override
  Future<void> stopListening() async {
    if (_status == SpeechServiceStatus.listening) {
      _status = SpeechServiceStatus.processing;
      onStatusChanged?.call(_status);
    }
  }

  @override
  Future<void> cancelListening() async {
    _status = SpeechServiceStatus.idle;
    onStatusChanged?.call(_status);
  }

  void emitPartial(String text) {
    onPartialResult?.call(text);
  }

  void emitFinal(String text, {double? confidence}) {
    _status = SpeechServiceStatus.processing;
    onStatusChanged?.call(_status);
    onFinalResult?.call(text, confidence: confidence);
    _status = SpeechServiceStatus.idle;
    onStatusChanged?.call(_status);
  }

  void emitError(SpeechServiceError error) {
    _errorMessage = error.message;
    _status = SpeechServiceStatus.error;
    onStatusChanged?.call(_status);
    onError?.call(error);
  }

  void setUnavailable() {
    available = false;
    _status = SpeechServiceStatus.unavailable;
    onStatusChanged?.call(_status);
  }

  @override
  void dispose() {
    onPartialResult = null;
    onFinalResult = null;
    onError = null;
    onStatusChanged = null;
  }
}
