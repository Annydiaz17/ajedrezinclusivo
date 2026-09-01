import 'package:flutter/material.dart';

import '../../core/accessibility/accessibility_controller.dart';
import '../../core/accessibility/accessibility_scope.dart';
import '../../core/accessibility/accessibility_settings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../models/board_coord.dart';
import '../../models/chess_piece.dart';
import '../../models/chess_tutor_context.dart';
import '../../models/game_play_state.dart';
import '../../models/game_setup.dart';
import '../../shared/widgets/accessible_button.dart';
import '../../shared/widgets/accessible_card.dart';
import '../../shared/widgets/main_layout.dart';
import '../ai/services/chess_tutor_service.dart';
import '../ai/widgets/chess_tutor_panel.dart';
import '../auth/auth_scope.dart';
import '../chess/board_selection_panel.dart';
import '../chess/chess_board.dart';
import '../chess/services/chess_game_controller.dart';
import '../chess/services/native_stockfish_engine.dart';
import '../chess/services/stockfish_engine.dart';
import '../chess/services/stockfish_service.dart';
import '../chess/widgets/promotion_dialog.dart';
import '../games/game_scope.dart';
import '../games/models/game.dart';
import '../games/services/game_controller.dart';
import '../games/services/game_service.dart';
import '../voice/models/parsed_chess_command.dart';
import '../voice/narration/game_narrator.dart';
import '../voice/services/device_speech_output_service.dart';
import '../voice/services/device_speech_service.dart';
import '../voice/services/fake_speech_output_service.dart';
import '../voice/services/speech_output_service.dart';
import '../voice/services/speech_service.dart';
import '../voice/services/voice_move_controller.dart';
import '../voice/voice_messages.dart';
import '../voice/widgets/voice_control_panel.dart';
import '../voice/widgets/voice_output_panel.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.setup,
    this.controller,
    this.stockfish,
    this.speechService,
    this.speechOutput,
    this.chessTutor,
  });

  final GameSetup setup;

  /// Permite inyectar el controlador (tests).
  final ChessGameController? controller;

  /// Permite inyectar Stockfish (tests con fake). Si es null y no hay
  /// [controller], se crea el motor nativo fuera de tests.
  final StockfishService? stockfish;

  /// Permite inyectar Speech-to-Text (tests con fake).
  final SpeechService? speechService;

  /// Permite inyectar Text-to-Speech (tests con fake).
  final SpeechOutputService? speechOutput;

  /// Permite inyectar el entrenador (tests con fake). Flutter no llama a Gemini.
  final ChessTutorService? chessTutor;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final ChessGameController _controller;
  late final bool _ownsController;
  late final bool _ownsOutput;
  late final bool _ownsTutor;
  late final VoiceMoveController _voice;
  late final SpeechOutputService _output;
  late final ChessTutorService _tutor;
  late final GameNarrator _narrator;
  final GlobalKey<ChessBoardState> _boardKey = GlobalKey<ChessBoardState>();
  BoardSelection _selection = const BoardSelection();
  String? _feedbackMessage;
  ParsedChessCommand? _confirmListenFor;
  AccessibilityController? _a11y;
  GameController? _games;
  bool _readyToNarrate = false;
  int _narratedPly = 0;
  bool _spokeThinking = false;
  int _lastPersistedPly = 0;
  bool _bootstrapped = false;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _ownsOutput = widget.speechOutput == null;
    _ownsTutor = widget.chessTutor == null;
    _controller = widget.controller ??
        ChessGameController(
          setup: widget.setup,
          stockfish: widget.stockfish ?? _maybeCreateNativeStockfish(),
        );
    _voice = VoiceMoveController(
      widget.speechService ?? DeviceSpeechService(),
    );
    _output = widget.speechOutput ?? _maybeCreateSpeechOutput();
    _tutor = widget.chessTutor ?? ChessTutorService();
    _narrator = GameNarrator(_output);
    _voice.onReadyToExecute = _onVoiceCommandReady;
    _controller.addListener(_onControllerChanged);
    _voice.addListener(_onVoiceChanged);
    _lastPersistedPly = widget.setup.resumeHistorySan.length;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _startNarratedMatch();
      }
    });
  }

  Future<void> _startNarratedMatch() async {
    try {
      await _output.initialize();
    } catch (_) {}
    if (!mounted) return;
    _syncVoiceSettings();
    await _bootstrapRemoteSession();
    if (!mounted) return;
    final resumed = widget.setup.isResume;
    if (resumed) {
      final computerToMove = _controller.hasComputerOpponent &&
          _controller.turn == _controller.computerColor &&
          !_controller.isGameOver;
      await _narrator.gameLoaded(
        sideToMove: _controller.turn,
        computerToMove: computerToMove,
      );
    } else {
      final computerFirst = _controller.hasComputerOpponent &&
          _controller.humanColor == PieceColor.black;
      await _narrator.matchStart(
        humanColor: _controller.humanColor,
        hasComputerOpponent: _controller.hasComputerOpponent,
        computerMovesFirst: computerFirst,
      );
    }
    if (!mounted) return;
    await _controller.startMatch(resumed: resumed);
    if (!mounted) return;
    _narratedPly = _controller.halfMoveCount;
    final opening = _controller.lastMove;
    if (opening != null && opening.fromComputer) {
      await _narrator.computerMove(
        move: opening,
        status: _controller.status,
        sideToMove: _controller.turn,
        humanWon: _humanWon,
      );
      _narratedPly = _controller.halfMoveCount;
    }
    _readyToNarrate = true;
    if (mounted) setState(() {});
  }

  Future<void> _bootstrapRemoteSession() async {
    if (_bootstrapped) return;
    _bootstrapped = true;
    final auth = AuthScope.maybeOf(context);
    final games = GameScope.maybeOf(context);
    if (auth == null || games == null || !auth.isAuthenticated) {
      return;
    }
    if (widget.setup.remoteGameId != null) {
      if (games.active?.id != widget.setup.remoteGameId) {
        final already = games.selected?.id == widget.setup.remoteGameId
            ? games.selected
            : await games.loadGame(widget.setup.remoteGameId!);
        if (already != null && already.canContinue) {
          games.attachExisting(already);
        }
      }
      return;
    }
    if (games.creating) {
      return;
    }
    await games.createGame(
      playerColor: _controller.humanColor,
      difficulty: widget.setup.difficulty,
      initialFen: startingFen,
    );
  }

  StockfishService? _maybeCreateNativeStockfish() {
    final bindingName = WidgetsBinding.instance.runtimeType.toString();
    if (bindingName.contains('Test')) {
      return null;
    }
    return StockfishService(engine: NativeStockfishEngine());
  }

  SpeechOutputService _maybeCreateSpeechOutput() {
    final bindingName = WidgetsBinding.instance.runtimeType.toString();
    if (bindingName.contains('Test')) {
      return FakeSpeechOutputService();
    }
    return DeviceSpeechOutputService();
  }

  bool? get _humanWon {
    if (!_controller.hasComputerOpponent) return null;
    if (_controller.status != GamePlayStatus.checkmate) return null;
    return _controller.winner == _controller.humanColor;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final a11y = AccessibilityScope.of(context);
    if (!identical(_a11y, a11y)) {
      _a11y?.removeListener(_syncVoiceSettings);
      _a11y = a11y;
      _a11y!.addListener(_syncVoiceSettings);
      _syncVoiceSettings();
    }
    final games = GameScope.maybeOf(context);
    if (!identical(_games, games)) {
      _games?.removeListener(_onGamesChanged);
      _games = games;
      _games?.addListener(_onGamesChanged);
    }
  }

  void _onGamesChanged() {
    if (mounted) setState(() {});
  }

  void _syncVoiceSettings() {
    final settings = _a11y?.settings;
    if (settings == null) return;
    _output.setEnabled(settings.voiceEnabled);
    // ignore: discarded_futures
    _output.setSpeedRate(settings.voiceSpeed.speechRate);
    // ignore: discarded_futures
    _output.setVolume(settings.voiceVolume);
    // ignore: discarded_futures
    _output.setPitch(settings.voicePitch.pitch);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _a11y?.removeListener(_syncVoiceSettings);
    _games?.removeListener(_onGamesChanged);
    _controller.removeListener(_onControllerChanged);
    _voice.removeListener(_onVoiceChanged);
    _voice.dispose();
    if (_ownsTutor) {
      _tutor.dispose();
    }
    if (_ownsOutput) {
      _output.dispose();
    }
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _onControllerChanged() {
    _voice.updateCanHumanMove(_controller.canHumanMove);
    _maybePersistMove();
    if (_readyToNarrate) {
      _narrateControllerChanges();
    }
    if (mounted) setState(() {});
  }

  bool get _persistingRemote =>
      widget.setup.remoteGameId != null ||
      (_games?.hasActiveSession ?? false) ||
      (_games?.creating ?? false);

  void _maybePersistMove() {
    final games = _games;
    if (games == null || !games.canPersist) return;
    final move = _controller.lastMove;
    if (move == null) return;
    final ply = _controller.halfMoveCount;
    if (ply <= _lastPersistedPly) return;
    _lastPersistedPly = ply;
    // ignore: discarded_futures
    _persistMove(games, move, ply);
  }

  Future<void> _persistMove(
    GameController games,
    LastMoveInfo move,
    int ply,
  ) async {
    await games.saveMove(
      SaveMoveInput.fromLastMove(
        move: move,
        ply: ply,
        fenAfter: _controller.fen,
        status: _controller.status,
      ),
    );
    if (!mounted || !_controller.isGameOver) return;
    final result = _finishResult;
    if (result == null) return;
    await games.finishGame(result: result, finalFen: _controller.fen);
  }

  GameResult? get _finishResult {
    if (!_controller.isGameOver) return null;
    if (_controller.status == GamePlayStatus.checkmate) {
      return _controller.winner == PieceColor.white
          ? GameResult.whiteWin
          : GameResult.blackWin;
    }
    if (_controller.status == GamePlayStatus.stalemate ||
        _controller.status == GamePlayStatus.draw) {
      return GameResult.draw;
    }
    return null;
  }

  Future<void> _abandon() async {
    final games = _games;
    if (games == null) return;
    final ok = await games.abandonGame();
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).maybePop();
    }
  }

  void _narrateControllerChanges() {
    if (_controller.isComputerThinking) {
      if (!_spokeThinking) {
        _spokeThinking = true;
        // ignore: discarded_futures
        _narrator.computerThinking();
      }
    } else {
      _spokeThinking = false;
    }

    final move = _controller.lastMove;
    if (move != null &&
        move.fromComputer &&
        _controller.halfMoveCount > _narratedPly) {
      _narratedPly = _controller.halfMoveCount;
      // ignore: discarded_futures
      _narrator.computerMove(
        move: move,
        status: _controller.status,
        sideToMove: _controller.turn,
        humanWon: _humanWon,
      );
    }
  }

  void _onVoiceChanged() {
    if (!mounted) return;
    setState(() {
      if (_voice.message.isNotEmpty) {
        _feedbackMessage = _voice.message;
      }
    });

    final pending = _voice.pendingCommand;
    if (pending == null) {
      _confirmListenFor = null;
      return;
    }
    if (_voice.isListening || identical(_confirmListenFor, pending)) {
      return;
    }
    _confirmListenFor = pending;
    // ignore: discarded_futures
    _promptAndListenForConfirm();
  }

  Future<void> _promptAndListenForConfirm() async {
    if (_output.isEnabled && _voice.message.isNotEmpty) {
      try {
        await _output.speak(_voice.message, priority: SpeechPriority.high);
      } catch (_) {}
    }
    if (!mounted) return;
    if (_voice.pendingCommand == null || _voice.isListening) return;
    await _voice.listenForConfirmation();
  }

  Future<void> _onSpeakPressed() async {
    final confirmMoves = AccessibilityScope.settingsOf(context).confirmMoves;
    final wasSpeaking = _output.isSpeaking;
    try {
      await _output.stop();
    } catch (_) {}
    if (wasSpeaking) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    if (!mounted) return;
    await _voice.toggleListening(
      canHumanMove: _controller.canHumanMove,
      confirmMoves: confirmMoves,
    );
    if (!mounted) return;
    if (_voice.message.isNotEmpty) {
      setState(() => _feedbackMessage = _voice.message);
    }
  }

  Future<void> _onVoiceCommandReady(ParsedChessCommand command) async {
    if (!_controller.canHumanMove) {
      setState(() => _feedbackMessage = VoiceMessages.computerTurn);
      return;
    }

    late MoveAttemptResult result;
    if (command.type == ParsedCommandType.castleKingside) {
      result = _controller.tryCastle(kingside: true);
    } else if (command.type == ParsedCommandType.castleQueenside) {
      result = _controller.tryCastle(kingside: false);
    } else {
      final from = BoardCoord.tryParse(command.from ?? '');
      final to = BoardCoord.tryParse(command.to ?? '');
      if (from == null || to == null) {
        setState(() => _feedbackMessage = VoiceMessages.unidentified);
        return;
      }
      result = _controller.tryMove(
        from: from,
        to: to,
        promotion: command.promotion,
      );
      if (result.needsPromotion) {
        await _narrator.promotionPrompt();
        if (!mounted) return;
        final choice = await showPromotionDialog(context);
        if (!mounted) return;
        if (choice == null) {
          _boardKey.currentState?.clearSelection();
          setState(() {
            _selection = const BoardSelection();
            _feedbackMessage = 'Promoción cancelada.';
          });
          return;
        }
        result = _controller.tryMove(from: from, to: to, promotion: choice);
      }
    }

    _boardKey.currentState?.clearSelection();
    setState(() {
      _selection = const BoardSelection();
      _feedbackMessage = _voiceResultMessage(result);
    });
    await _narrateHumanResult(result);
  }

  String _voiceResultMessage(MoveAttemptResult result) {
    if (result.type == MoveAttemptResultType.illegal) {
      return VoiceMessages.illegal;
    }
    if (result.type == MoveAttemptResultType.wrongTurn) {
      return VoiceMessages.computerTurn;
    }
    if (result.isSuccess &&
        _controller.hasComputerOpponent &&
        !_controller.isGameOver) {
      return VoiceMessages.executedComputerTurn;
    }
    return result.message;
  }

  Future<void> _onSelectionChanged(BoardSelection selection) async {
    if (!_controller.canHumanMove) {
      _boardKey.currentState?.clearSelection();
      setState(() {
        _selection = const BoardSelection();
        _feedbackMessage = _controller.isComputerThinking
            ? 'La computadora está pensando...'
            : 'No es tu turno.';
      });
      return;
    }

    setState(() {
      _selection = selection;
      _feedbackMessage = null;
    });

    if (selection.hasOrigin && !selection.hasDestination) {
      final piece = _controller.pieceAt(selection.origin!);
      if (piece == null) {
        _boardKey.currentState?.clearSelection();
        setState(() {
          _selection = const BoardSelection();
          _feedbackMessage = 'La casilla de origen está vacía.';
        });
        return;
      }
      if (piece.color != _controller.humanColor) {
        _boardKey.currentState?.clearSelection();
        setState(() {
          _selection = const BoardSelection();
          _feedbackMessage = 'Esas piezas las mueve la computadora.';
        });
        return;
      }
      if (piece.color != _controller.turn) {
        final side = piece.color == PieceColor.white ? 'blancas' : 'negras';
        _boardKey.currentState?.clearSelection();
        setState(() {
          _selection = const BoardSelection();
          _feedbackMessage = 'No es el turno de las piezas $side.';
        });
        return;
      }
      return;
    }

    if (!selection.hasOrigin || !selection.hasDestination) {
      return;
    }

    final from = selection.origin!;
    final to = selection.destination!;

    var result = _controller.tryMove(from: from, to: to);

    if (result.needsPromotion) {
      await _narrator.promotionPrompt();
      if (!mounted) return;
      final choice = await showPromotionDialog(context);
      if (!mounted) return;
      if (choice == null) {
        _boardKey.currentState?.clearSelection();
        setState(() {
          _selection = const BoardSelection();
          _feedbackMessage = 'Promoción cancelada.';
        });
        return;
      }
      result = _controller.tryMove(from: from, to: to, promotion: choice);
    }

    _boardKey.currentState?.clearSelection();
    setState(() {
      _selection = const BoardSelection();
      _feedbackMessage = result.message;
    });
    await _narrateHumanResult(result);
  }

  Future<void> _narrateHumanResult(MoveAttemptResult result) async {
    if (result.type == MoveAttemptResultType.illegal) {
      await _narrator.illegal();
      return;
    }
    if (!result.isSuccess || result.move == null) return;
    _narratedPly = _controller.halfMoveCount;
    _spokeThinking = _controller.hasComputerOpponent && !_controller.isGameOver;
    await _narrator.userMove(
      move: result.move!,
      status: _controller.status,
      sideToMove: _controller.turn,
      humanWon: _humanWon,
    );
  }

  void _toggleVoice() {
    final a11y = AccessibilityScope.of(context);
    a11y.setVoiceEnabled(!a11y.settings.voiceEnabled);
  }

  void _repeatLast() {
    // ignore: discarded_futures
    _output.repeatLast();
  }

  void _undo() {
    final ok = _controller.undo();
    _voice.resetSession();
    _boardKey.currentState?.clearSelection();
    setState(() {
      _selection = const BoardSelection();
      _feedbackMessage = ok
          ? _controller.announcement
          : 'No hay movimientos para deshacer.';
    });
  }

  void _reset() {
    _controller.reset();
    _voice.resetSession();
    _boardKey.currentState?.clearSelection();
    setState(() {
      _selection = const BoardSelection();
      _feedbackMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final setup = widget.setup;
    final history = _controller.historyPairs;
    final announcement = _feedbackMessage ?? _controller.announcement;
    final engineError = _controller.opponentStatus == OpponentEngineStatus.error;
    final syncMessage = _games?.syncMessage;

    return MainLayout(
      title: 'Partida',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageTitle('Partida de ajedrez'),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${_controller.hasComputerOpponent ? 'Juegas contra la computadora. ' : 'Partida local. '}'
            'Tu color: ${_controller.humanColorLabel}. '
            'Orientación: ${_controller.whiteAtBottom ? 'blancas abajo' : 'negras abajo'}.',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.xl),
          AccessibleCard(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: ChessBoard(
              key: _boardKey,
              position: _controller.position,
              orientationWhiteAtBottom: _controller.whiteAtBottom,
              interactive: _controller.canHumanMove,
              onSelectionChanged: _onSelectionChanged,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          BoardSelectionPanel(selection: _selection),
          const SizedBox(height: AppSpacing.lg),
          Semantics(
            liveRegion: true,
            container: true,
            label: announcement,
            child: AccessibleCard(
              child: Text(
                announcement,
                style: textTheme.bodyLarge?.copyWith(
                  color: palette.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          if (syncMessage != null ||
              (_games?.hasFailedSync ?? false) ||
              (_games?.isSyncing ?? false)) ...[
            const SizedBox(height: AppSpacing.md),
            Semantics(
              liveRegion: true,
              container: true,
              label: syncMessage ?? _games?.syncStatusLabel,
              child: AccessibleCard(
                child: Text(
                  syncMessage ?? _games!.syncStatusLabel,
                  style: textTheme.bodyLarge?.copyWith(
                    color: palette.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            if (_games?.hasFailedSync == true) ...[
              const SizedBox(height: AppSpacing.md),
              AccessibleButton(
                icon: Icons.refresh,
                label: 'Reintentar sincronización',
                semanticHint:
                    'Vuelve a enviar las jugadas que no se guardaron, sin duplicarlas',
                onPressed: _games!.retrying ? null : () => _games!.retrySync(),
              ),
            ],
          ],
          if (engineError) ...[
            const SizedBox(height: AppSpacing.md),
            AccessibleButton(
              icon: Icons.refresh,
              label: 'Reintentar',
              semanticHint: 'Reintentar iniciar el oponente de computadora',
              onPressed: () => _controller.retryOpponent(),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          VoiceControlPanel(
            controller: _voice,
            onSpeakPressed: _onSpeakPressed,
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Estado', style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.md),
          AccessibleCard(
            semanticLabel:
                'Tu color: ${_controller.humanColorLabel}. '
                'Nivel: ${setup.difficulty.label}. '
                'Turno: ${_controller.turnActorLabel}. '
                'Estado: ${_controller.statusLabel}. '
                'Último movimiento: ${_controller.lastMoveSan ?? 'ninguno'}. '
                'Movimientos: ${_controller.halfMoveCount}. '
                'Sincronización: ${_games == null || !_games!.canPersist ? 'Local' : _games!.syncStatusLabel}.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _StatusLine(
                  label: 'Tu color',
                  value: _controller.humanColorLabel,
                ),
                const SizedBox(height: AppSpacing.sm),
                _StatusLine(label: 'Nivel', value: setup.difficulty.label),
                const SizedBox(height: AppSpacing.sm),
                _StatusLine(label: 'Turno', value: _controller.turnActorLabel),
                const SizedBox(height: AppSpacing.sm),
                _StatusLine(label: 'Estado', value: _controller.statusLabel),
                const SizedBox(height: AppSpacing.sm),
                _StatusLine(
                  label: 'Último movimiento',
                  value: _controller.lastMoveSan ?? '—',
                ),
                const SizedBox(height: AppSpacing.sm),
                _StatusLine(
                  label: 'Movimientos',
                  value: '${_controller.halfMoveCount}',
                ),
                const SizedBox(height: AppSpacing.sm),
                _StatusLine(
                  label: 'Modo',
                  value: _controller.hasComputerOpponent
                      ? 'Contra la computadora'
                      : 'Dos jugadores locales',
                ),
                const SizedBox(height: AppSpacing.sm),
                _StatusLine(
                  label: 'Sincronización',
                  value: _games == null || !_games!.canPersist
                      ? 'Local'
                      : _games!.syncStatusLabel,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          AccessibleButton(
            icon: Icons.undo,
            label: 'Deshacer movimiento',
            variant: AccessibleButtonVariant.secondary,
            onPressed: _persistingRemote
                ? null
                : (_controller.canHumanMove || _controller.isGameOver
                    ? _undo
                    : null),
          ),
          const SizedBox(height: AppSpacing.md),
          AccessibleButton(
            icon: Icons.replay,
            label: 'Reiniciar partida',
            variant: AccessibleButtonVariant.secondary,
            onPressed: _persistingRemote ? null : _reset,
          ),
          if (_games?.active?.isActive == true) ...[
            const SizedBox(height: AppSpacing.md),
            AccessibleButton(
              icon: Icons.flag,
              label: 'Abandonar partida',
              variant: AccessibleButtonVariant.secondary,
              semanticHint: 'Marca la partida como abandonada y vuelve atrás',
              onPressed: _abandon,
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          VoiceOutputPanel(
            output: _output,
            voiceEnabled: AccessibilityScope.settingsOf(context).voiceEnabled,
            onToggleVoice: _toggleVoice,
            onRepeat: _repeatLast,
          ),
          const SizedBox(height: AppSpacing.xl),
          ChessTutorPanel(
            service: _tutor,
            output: _output,
            buildContext: (question) => ChessTutorContext.fromGame(
              question: question,
              game: _controller,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          Text('Movimientos', style: textTheme.titleLarge),
          const SizedBox(height: AppSpacing.sm),
          Text(
            history.isEmpty
                ? 'Aún no hay movimientos.'
                : 'Historial real de la partida.',
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          AccessibleCard(
            semanticLabel: history.isEmpty
                ? 'Historial vacío'
                : 'Historial: ${history.join('. ')}',
            child: history.isEmpty
                ? Text('Sin movimientos', style: textTheme.bodyLarge)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < history.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.sm),
                        Semantics(
                          label: history[i],
                          child: Text(
                            history[i],
                            style: textTheme.bodyLarge?.copyWith(
                              color: palette.ink,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text('$label:', style: textTheme.titleMedium),
        ),
        Expanded(
          flex: 3,
          child: Text(value, style: textTheme.bodyLarge),
        ),
      ],
    );
  }
}
