import 'package:flutter/foundation.dart';

import '../models/parsed_chess_command.dart';
import '../parsers/chess_voice_parser.dart';
import '../voice_messages.dart';
import 'speech_service.dart';

enum VoiceUiStatus {
  idle,
  initializing,
  listening,
  processing,
  awaitingConfirmation,
  error,
  unavailable,
}

/// Orquesta Speech-to-Text → parser → confirmación opcional.
/// Nunca llama a `chess_controller` directamente.
class VoiceMoveController extends ChangeNotifier {
  VoiceMoveController(
    this._speech, {
    this.parser = const ChessVoiceParser(),
  }) {
    _speech.onPartialResult = _onPartial;
    _speech.onFinalResult = _onFinal;
    _speech.onError = _onError;
    _speech.onStatusChanged = _onSpeechStatus;
  }

  final SpeechService _speech;
  final ChessVoiceParser parser;

  VoiceUiStatus _status = VoiceUiStatus.idle;
  String _message = '';
  String? _recognizedText;
  ParsedChessCommand? _pendingCommand;
  bool _sessionConsumed = false;
  bool _confirmMoves = true;
  bool _canHumanMove = true;

  /// El comando listo se entrega a [ChessGameController] desde la UI.
  void Function(ParsedChessCommand command)? onReadyToExecute;

  VoiceUiStatus get status => _status;
  String get message => _message;
  String? get recognizedText => _recognizedText;
  ParsedChessCommand? get pendingCommand => _pendingCommand;
  bool get isListening => _status == VoiceUiStatus.listening;
  bool get awaitingConfirmation => _pendingCommand != null;
  bool get micEnabledForMoves =>
      _canHumanMove && _status != VoiceUiStatus.initializing;

  String get buttonLabel =>
      isListening ? VoiceMessages.stopListeningLabel : VoiceMessages.speakMoveLabel;

  String get buttonSemanticLabel => isListening
      ? 'Detener escucha'
      : 'Hablar movimiento';

  String get buttonSemanticHint => isListening
      ? 'Detiene el reconocimiento de voz'
      : 'Dicta un movimiento de ajedrez';

  String get accessibilityAnnouncement {
    if (awaitingConfirmation) {
      final cmd = _pendingCommand!;
      final prefix = isListening ? '${VoiceMessages.listeningA11y} ' : '';
      return '$prefix${VoiceMessages.understoodA11y(cmd.spokenDescription)} '
          '${VoiceMessages.confirmA11y(cmd.from ?? '', cmd.to ?? '')} '
          '${VoiceMessages.sayYesToConfirm}';
    }
    if (_status == VoiceUiStatus.listening) {
      return VoiceMessages.listeningA11y;
    }
    return _message;
  }

  void updateCanHumanMove(bool canHumanMove) {
    _canHumanMove = canHumanMove;
    if (!canHumanMove && isListening) {
      // ignore: discarded_futures
      _speech.cancelListening();
      _setIdle();
    }
  }

  Future<void> toggleListening({
    required bool canHumanMove,
    required bool confirmMoves,
  }) async {
    _canHumanMove = canHumanMove;
    _confirmMoves = confirmMoves;

    if (isListening) {
      await _speech.stopListening();
      _setStatus(VoiceUiStatus.processing, VoiceMessages.listening);
      return;
    }

    if (!canHumanMove && !awaitingConfirmation) {
      _pendingCommand = null;
      _setStatus(VoiceUiStatus.idle, VoiceMessages.computerTurn);
      return;
    }

    final keepPending = awaitingConfirmation;
    if (!keepPending) {
      _pendingCommand = null;
    }
    await _beginListening(
      keepPending ? VoiceMessages.sayYesToConfirm : VoiceMessages.initializing,
    );
  }

  /// Tras entender un movimiento, vuelve a escuchar sí/no sin borrar lo pendiente.
  Future<void> listenForConfirmation() async {
    if (_pendingCommand == null || isListening) return;
    await _beginListening(VoiceMessages.sayYesToConfirm);
  }

  Future<void> _beginListening(String initializingMessage) async {
    _recognizedText = null;
    _sessionConsumed = false;
    _setStatus(VoiceUiStatus.initializing, initializingMessage);

    final outcome = await _speech.startListening();
    if (_pendingCommand == null &&
        initializingMessage == VoiceMessages.sayYesToConfirm) {
      await _speech.cancelListening();
      _setIdle();
      return;
    }
    switch (outcome) {
      case SpeechStartOutcome.started:
        _setStatus(
          VoiceUiStatus.listening,
          initializingMessage == VoiceMessages.sayYesToConfirm
              ? VoiceMessages.sayYesToConfirm
              : VoiceMessages.listening,
        );
      case SpeechStartOutcome.permissionDenied:
        _setStatus(VoiceUiStatus.error, VoiceMessages.permissionDenied);
      case SpeechStartOutcome.unavailable:
        _setStatus(VoiceUiStatus.unavailable, VoiceMessages.unavailable);
      case SpeechStartOutcome.failed:
        _setStatus(VoiceUiStatus.error, VoiceMessages.notUnderstood);
    }
  }

  void confirmPending() {
    final command = _pendingCommand;
    if (command == null) return;
    _pendingCommand = null;
    _recognizedText = null;
    if (isListening || _status == VoiceUiStatus.initializing) {
      // ignore: discarded_futures
      _speech.cancelListening();
    }
    _setStatus(VoiceUiStatus.idle, VoiceMessages.understoodA11y(command.spokenDescription));
    onReadyToExecute?.call(command);
  }

  void cancelPending() {
    _pendingCommand = null;
    _recognizedText = null;
    if (isListening || _status == VoiceUiStatus.initializing) {
      // ignore: discarded_futures
      _speech.cancelListening();
    }
    _setIdle();
  }

  void resetSession() {
    _pendingCommand = null;
    _recognizedText = null;
    _sessionConsumed = false;
    if (isListening) {
      // ignore: discarded_futures
      _speech.cancelListening();
    }
    _setIdle();
  }

  void _onPartial(String text) {
    if (_sessionConsumed) return;
    _recognizedText = text;
    notifyListeners();
  }

  void _onFinal(String text, {double? confidence}) {
    if (_sessionConsumed) return;
    _sessionConsumed = true;
    _recognizedText = text;

    final pending = _pendingCommand;
    if (pending != null) {
      if (_isAffirmative(text)) {
        confirmPending();
        return;
      }
      if (_isNegative(text)) {
        cancelPending();
        return;
      }
      final confirmationParse = parser.parse(text, confidence: confidence);
      if (confirmationParse.isSuccess &&
          _isSameCommand(pending, confirmationParse.command!)) {
        confirmPending();
        return;
      }
    }

    _setStatus(VoiceUiStatus.processing, VoiceMessages.recognized(text));

    if (text.trim().isEmpty) {
      _setStatus(VoiceUiStatus.error, VoiceMessages.noSpeech);
      return;
    }

    final parsed = parser.parse(text, confidence: confidence);
    if (!parsed.isSuccess) {
      _setStatus(
        VoiceUiStatus.error,
        parsed.failure?.message ?? VoiceMessages.notUnderstood,
      );
      return;
    }

    final command = parsed.command!;
    _announceUnderstood(command);

    if (_confirmMoves) {
      _pendingCommand = command;
      _setStatus(
        VoiceUiStatus.awaitingConfirmation,
        VoiceMessages.understood(command.spokenDescription),
      );
      return;
    }

    _pendingCommand = null;
    _setStatus(
      VoiceUiStatus.idle,
      VoiceMessages.understoodA11y(command.spokenDescription),
    );
    onReadyToExecute?.call(command);
  }

  void _onError(SpeechServiceError error) {
    if (_pendingCommand != null) {
      _sessionConsumed = false;
      _setStatus(
        VoiceUiStatus.awaitingConfirmation,
        VoiceMessages.understood(_pendingCommand!.spokenDescription),
      );
      return;
    }
    if (_sessionConsumed && _status != VoiceUiStatus.listening) return;
    _sessionConsumed = true;
    if (error.isPermission) {
      _setStatus(VoiceUiStatus.error, VoiceMessages.permissionDenied);
      return;
    }
    if (error.isTimeout) {
      _setStatus(VoiceUiStatus.error, VoiceMessages.noSpeech);
      return;
    }
    if (error.isAudio) {
      _setStatus(VoiceUiStatus.error, VoiceMessages.microphoneUnavailable);
      return;
    }
    _setStatus(VoiceUiStatus.error, VoiceMessages.notUnderstood);
  }

  void _onSpeechStatus(SpeechServiceStatus status) {
    if (status == SpeechServiceStatus.listening &&
        _status != VoiceUiStatus.listening) {
      _setStatus(VoiceUiStatus.listening, VoiceMessages.listening);
    }
  }

  void _announceUnderstood(ParsedChessCommand command) {
    _message = VoiceMessages.understoodA11y(command.spokenDescription);
  }

  bool _isSameCommand(ParsedChessCommand a, ParsedChessCommand b) {
    return a.type == b.type && a.from == b.from && a.to == b.to;
  }

  bool _isAffirmative(String text) {
    final normalized = parser.normalize(text);
    return RegExp(
      r'(^|\b)(si|sip|ok|okay|vale|confirmar|confirmo|confirmas|correcto|adelante|dale)(\b|$)',
    ).hasMatch(normalized);
  }

  bool _isNegative(String text) {
    final normalized = parser.normalize(text);
    return RegExp(r'(^|\b)(no|cancelar|cancela)(\b|$)').hasMatch(normalized);
  }

  void _setIdle() {
    _setStatus(VoiceUiStatus.idle, '');
  }

  void _setStatus(VoiceUiStatus status, String message) {
    _status = status;
    _message = message;
    notifyListeners();
  }

  @override
  void dispose() {
    _speech.onPartialResult = null;
    _speech.onFinalResult = null;
    _speech.onError = null;
    _speech.onStatusChanged = null;
    _speech.dispose();
    super.dispose();
  }
}
