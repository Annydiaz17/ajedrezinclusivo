import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'speech_service.dart';

/// Implementación real sobre `speech_to_text` 7.4.0.
class DeviceSpeechService implements SpeechService {
  DeviceSpeechService({SpeechToText? speech}) : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;

  SpeechServiceStatus _status = SpeechServiceStatus.idle;
  bool _available = false;
  bool _permissionDenied = false;
  String? _errorMessage;
  String _lastPartial = '';
  bool _finalDelivered = false;

  static const Duration listenFor = Duration(seconds: 20);
  static const Duration pauseFor = Duration(seconds: 5);

  @override
  SpeechServiceStatus get status => _status;

  @override
  bool get isListening => _status == SpeechServiceStatus.listening;

  @override
  bool get isAvailable => _available;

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
    if (_available && _speech.isAvailable) return true;
    _setStatus(SpeechServiceStatus.initializing);
    try {
      final ok = await _speech.initialize(
        onError: _handlePlatformError,
        onStatus: _handlePlatformStatus,
        options: [
          SpeechToText.androidNoBluetooth,
          SpeechToText.iosNoBluetooth,
        ],
      );
      _available = ok;
      if (!ok) {
        final granted = await _speech.hasPermission;
        if (!granted) {
          _permissionDenied = true;
          _setStatus(SpeechServiceStatus.error);
          _errorMessage = 'permission_denied';
          return false;
        }
        _setStatus(SpeechServiceStatus.unavailable);
        _errorMessage = 'unavailable';
        return false;
      }
      _permissionDenied = false;
      _setStatus(SpeechServiceStatus.idle);
      return true;
    } catch (_) {
      _available = false;
      _setStatus(SpeechServiceStatus.unavailable);
      _errorMessage = 'unavailable';
      return false;
    }
  }

  @override
  Future<SpeechStartOutcome> startListening() async {
    if (_permissionDenied) {
      final granted = await _speech.hasPermission;
      if (!granted) {
        return SpeechStartOutcome.permissionDenied;
      }
      _permissionDenied = false;
    }

    if (!_available) {
      final ok = await initialize();
      if (!ok) {
        if (_permissionDenied) return SpeechStartOutcome.permissionDenied;
        if (_status == SpeechServiceStatus.unavailable) {
          return SpeechStartOutcome.unavailable;
        }
        return SpeechStartOutcome.failed;
      }
    }

    _lastPartial = '';
    _finalDelivered = false;
    _errorMessage = null;

    try {
      final localeId = await _resolveSpanishLocale();
      await _speech.listen(
        onResult: _handleResult,
        listenOptions: SpeechListenOptions(
          listenFor: listenFor,
          pauseFor: pauseFor,
          partialResults: true,
          cancelOnError: false,
          listenMode: ListenMode.dictation,
          localeId: localeId,
        ),
      );
      _setStatus(SpeechServiceStatus.listening);
      return SpeechStartOutcome.started;
    } on SpeechToTextNotInitializedException {
      _setStatus(SpeechServiceStatus.unavailable);
      return SpeechStartOutcome.unavailable;
    } on ListenFailedException {
      _setStatus(SpeechServiceStatus.error);
      _errorMessage = 'listen_failed';
      return SpeechStartOutcome.failed;
    } catch (_) {
      _setStatus(SpeechServiceStatus.error);
      _errorMessage = 'listen_failed';
      return SpeechStartOutcome.failed;
    }
  }

  @override
  Future<void> stopListening() async {
    if (!_speech.isListening && _status != SpeechServiceStatus.listening) {
      return;
    }
    _setStatus(SpeechServiceStatus.processing);
    await _speech.stop();
  }

  @override
  Future<void> cancelListening() async {
    _finalDelivered = true;
    if (_speech.isAvailable) {
      await _speech.cancel();
    }
    _setStatus(SpeechServiceStatus.idle);
  }

  @override
  void dispose() {
    onPartialResult = null;
    onFinalResult = null;
    onError = null;
    onStatusChanged = null;
    if (_speech.isListening) {
      // ignore: discarded_futures
      _speech.cancel();
    }
  }

  void _handleResult(SpeechRecognitionResult result) {
    final text = result.recognizedWords.trim();
    if (!result.finalResult) {
      _lastPartial = text;
      onPartialResult?.call(text);
      return;
    }
    _deliverFinal(text, confidence: result.confidence);
  }

  void _handlePlatformStatus(String status) {
    if (status == SpeechToText.listeningStatus) {
      _setStatus(SpeechServiceStatus.listening);
      return;
    }
    if (status == SpeechToText.doneStatus ||
        status == SpeechToText.notListeningStatus) {
      if (!_finalDelivered) {
        _deliverFinal(_lastPartial);
      } else if (_status == SpeechServiceStatus.listening ||
          _status == SpeechServiceStatus.processing) {
        _setStatus(SpeechServiceStatus.idle);
      }
    }
  }

  void _handlePlatformError(SpeechRecognitionError error) {
    final mapped = SpeechServiceError(
      code: error.errorMsg,
      message: error.errorMsg,
      permanent: error.permanent,
    );
    _errorMessage = error.errorMsg;
    _setStatus(SpeechServiceStatus.error);
    onError?.call(mapped);
  }

  void _deliverFinal(String text, {double? confidence}) {
    if (_finalDelivered) return;
    _finalDelivered = true;
    _setStatus(SpeechServiceStatus.processing);
    final value = confidence != null && confidence >= 0 ? confidence : null;
    onFinalResult?.call(text, confidence: value);
    _setStatus(SpeechServiceStatus.idle);
  }

  Future<String?> _resolveSpanishLocale() async {
    try {
      final locales = await _speech.locales();
      if (locales.isEmpty) {
        return null;
      }
      const preferred = [
        'es_ES',
        'es-ES',
        'es_MX',
        'es-MX',
        'es_US',
        'es-US',
        'es_CO',
        'es-CO',
      ];
      for (final id in preferred) {
        for (final locale in locales) {
          if (locale.localeId == id) return locale.localeId;
        }
      }
      for (final locale in locales) {
        final id = locale.localeId.toLowerCase();
        if (id.startsWith('es')) return locale.localeId;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  void _setStatus(SpeechServiceStatus next) {
    _status = next;
    onStatusChanged?.call(next);
  }
}
