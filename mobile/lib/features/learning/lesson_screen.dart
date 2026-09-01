import 'package:flutter/material.dart';

import '../../core/accessibility/accessibility_controller.dart';
import '../../core/accessibility/accessibility_scope.dart';
import '../../core/accessibility/accessibility_settings.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_tokens.dart';
import '../../features/auth/auth_scope.dart';
import '../../shared/widgets/accessible_button.dart';
import '../../shared/widgets/accessible_card.dart';
import '../../shared/widgets/main_layout.dart';
import '../voice/services/device_speech_output_service.dart';
import '../voice/services/fake_speech_output_service.dart';
import '../voice/services/speech_output_service.dart';
import 'exercises/exercise_evaluator.dart';
import 'exercises/exercise_result.dart';
import 'exercises/lesson_exercise.dart';
import 'exercises/lesson_exercise_resolver.dart';
import 'learning_messages.dart';
import 'learning_scope.dart';
import 'models/learning_enums.dart';
import 'models/learning_lesson.dart';
import 'models/learning_lesson_step.dart';
import 'narration/lesson_narrator.dart';
import 'progress/lesson_progress.dart';
import 'widgets/lesson_exercise_view.dart';
import 'widgets/lesson_progress_view.dart';
import 'widgets/lesson_step_view.dart';

class LessonScreen extends StatefulWidget {
  const LessonScreen({
    super.key,
    required this.lessonId,
    this.speechOutput,
  });

  final String lessonId;

  /// Permite inyectar TTS en pruebas. La UI no usa flutter_tts.
  final SpeechOutputService? speechOutput;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  int _stepIndex = 0;
  bool _completed = false;
  bool _indexReady = false;
  bool _isNarrating = false;
  bool _initFailed = false;
  int _narrationGen = 0;
  String? _narrationMessage;
  late final SpeechOutputService _output;
  late final bool _ownsOutput;
  late final LessonNarrator _narrator;
  AccessibilityController? _a11y;
  final _evaluator = const ExerciseEvaluator();
  final Map<String, String> _selectedOption = {};
  final Map<String, ExerciseResult> _results = {};
  final Set<String> _continuedExercises = {};
  LessonProgress? _local;

  @override
  void initState() {
    super.initState();
    _ownsOutput = widget.speechOutput == null;
    _output = widget.speechOutput ?? _maybeCreateSpeechOutput();
    _narrator = LessonNarrator(_output);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _load();
      _initOutput();
    });
  }

  SpeechOutputService _maybeCreateSpeechOutput() {
    final bindingName = WidgetsBinding.instance.runtimeType.toString();
    if (bindingName.contains('Test')) {
      return FakeSpeechOutputService();
    }
    return DeviceSpeechOutputService();
  }

  Future<void> _initOutput() async {
    try {
      await _output.initialize();
      _syncVoiceSettings();
    } catch (_) {
      _initFailed = true;
    }
    if (mounted) setState(() {});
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

  Future<void> _load() async {
    final learning = LearningScope.maybeOf(context);
    if (learning == null) return;
    await learning.loadLesson(widget.lessonId);
    if (!mounted) return;
    final lesson = learning.selected;
    final pages = lesson == null
        ? const <LearningLessonStep>[]
        : LessonExerciseResolver.pagesFor(lesson);
    final local = await learning.loadLocalProgress(
      widget.lessonId,
      totalSteps: pages.length,
    );
    if (!mounted) return;
    var index = 0;
    if (pages.isNotEmpty) {
      if (local.status != LessonProgressStatus.notStarted) {
        index = local.currentIndex.clamp(0, pages.length - 1);
      } else {
        final remote = learning.progressFor(widget.lessonId);
        if (remote.currentStep > 0) {
          final found =
              pages.indexWhere((step) => step.order == remote.currentStep);
          if (found >= 0) index = found;
        }
      }
    }
    final continued = <String>{};
    if (lesson != null) {
      for (final step in pages) {
        if (local.completedStepIds.contains(step.id) &&
            _exerciseFor(lesson, step) != null) {
          continued.add(step.id);
        }
      }
    }
    setState(() {
      _stepIndex = index;
      _indexReady = true;
      _local = local;
      _completed = local.isCompleted ||
          learning.progressFor(widget.lessonId).isCompleted;
      _continuedExercises
        ..clear()
        ..addAll(continued);
    });
  }

  List<LearningLessonStep> _pages(LearningLesson? lesson) {
    if (lesson == null) return const [];
    return LessonExerciseResolver.pagesFor(lesson);
  }

  int get _stepCount =>
      _pages(LearningScope.maybeOf(context)?.selected).length;

  bool get _isFirst => _stepIndex <= 0;

  bool get _isLast => _stepCount == 0 || _stepIndex >= _stepCount - 1;

  Future<void> _goTo(int index, {bool completeLeaving = false}) async {
    final learning = LearningScope.maybeOf(context);
    if (_isNarrating) {
      await _stopNarration();
    }
    if (!mounted) return;
    final lesson = learning?.selected;
    final pages = _pages(lesson);
    if (pages.isEmpty) return;
    final next = index.clamp(0, pages.length - 1);
    var progress = _progressFor(pages.length);
    if (completeLeaving) {
      progress = progress.markStepCompleted(
        pages[_stepIndex].id,
        currentIndex: next,
      );
    } else {
      progress = progress.moveTo(next);
    }
    setState(() {
      _stepIndex = next;
      _local = progress;
      _completed = progress.isCompleted || _completed;
    });
    await learning?.saveLocalProgress(progress);
  }

  LessonProgress _progressFor(int totalSteps) {
    return _local ??
        LessonProgress.empty(
          lessonId: widget.lessonId,
          ownerId: LearningScope.maybeOf(context)?.progressOwnerId ??
              LessonProgress.guestOwner,
          totalSteps: totalSteps,
        );
  }

  LessonExercise? _exerciseFor(LearningLesson lesson, LearningLessonStep step) {
    return LessonExerciseResolver.resolve(lesson: lesson, step: step);
  }

  Future<void> _finish() async {
    final learning = LearningScope.maybeOf(context);
    final authenticated = AuthScope.maybeOf(context)?.isAuthenticated ?? false;
    if (learning == null) return;
    final pages = _pages(learning.selected);
    if (pages.isNotEmpty) {
      final progress = _progressFor(pages.length).markStepCompleted(
        pages[_stepIndex].id,
        currentIndex: _stepIndex,
      );
      await learning.saveLocalProgress(progress);
      if (!mounted) return;
      setState(() {
        _local = progress;
        _completed = true;
      });
    } else {
      setState(() => _completed = true);
    }
    if (authenticated) {
      await learning.completeLesson(widget.lessonId);
    } else {
      learning.completeLesson(widget.lessonId);
    }
    if (!mounted) return;
    setState(() => _completed = true);
  }

  void _backToLessons() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
      return;
    }
    navigator.pushReplacementNamed(AppRoutes.learn);
  }

  Future<void> _listen() async {
    final settings = _a11y?.settings;
    if (settings != null && !settings.voiceEnabled) {
      setState(() => _narrationMessage = LearningMessages.voiceDisabled);
      return;
    }
    if (_initFailed) {
      setState(() => _narrationMessage = LearningMessages.narrationFailed);
      return;
    }
    final learning = LearningScope.maybeOf(context);
    final lesson = learning?.selected;
    if (lesson == null) return;
    final pages = _pages(lesson);
    if (pages.isEmpty) return;
    final step = pages[_stepIndex];
    final exercise = _exerciseFor(lesson, step);
    final gen = ++_narrationGen;
    setState(() {
      _isNarrating = true;
      _narrationMessage = LearningMessages.narrationPlaying;
    });
    try {
      if (exercise != null) {
        await _narrator.narrateExercise(
          exercise,
          result: _results[step.id],
        );
      } else {
        await _narrator.narrate(
          lesson: lesson,
          step: step,
          stepNumber: _stepIndex + 1,
        );
      }
    } catch (_) {
      if (!mounted || gen != _narrationGen) return;
      setState(() {
        _isNarrating = false;
        _narrationMessage = LearningMessages.narrationFailed;
      });
      return;
    }
    if (!mounted || gen != _narrationGen) return;
    setState(() => _isNarrating = false);
  }

  void _selectOption(String stepId, String optionId) {
    if (_results.containsKey(stepId)) return;
    setState(() => _selectedOption[stepId] = optionId);
  }

  void _submitExercise(LessonExercise exercise, String stepId) {
    final selected = _selectedOption[stepId];
    if (selected == null || _results.containsKey(stepId)) return;
    final result = _evaluator.evaluate(
      exercise: exercise,
      selectedOptionId: selected,
    );
    setState(() => _results[stepId] = result);
  }

  Future<void> _continueExercise(String stepId) async {
    final learning = LearningScope.maybeOf(context);
    if (_isNarrating) {
      await _stopNarration(announce: false);
    }
    if (!mounted) return;
    if (_isLast) {
      final pages = _pages(learning?.selected);
      if (pages.isEmpty) return;
      final progress = _progressFor(pages.length).markStepCompleted(
        stepId,
        currentIndex: _stepIndex,
      );
      setState(() {
        _continuedExercises.add(stepId);
        _local = progress;
        _completed = progress.isCompleted || _completed;
      });
      await learning?.saveLocalProgress(progress);
      return;
    }
    setState(() => _continuedExercises.add(stepId));
    await _goTo(_stepIndex + 1, completeLeaving: true);
  }

  Future<void> _stopNarration({bool announce = true}) async {
    _narrationGen++;
    try {
      await _narrator.stop();
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _isNarrating = false;
      if (announce) {
        _narrationMessage = LearningMessages.narrationStopped;
      }
    });
  }

  @override
  void dispose() {
    _a11y?.removeListener(_syncVoiceSettings);
    _narrationGen++;
    _output.stop();
    if (_ownsOutput) {
      _output.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final learning = LearningScope.of(context);
    final textTheme = Theme.of(context).textTheme;
    final lesson = learning.selected;
    final pages = _pages(lesson);
    final fallback = _output.languageFallbackMessage;
    final currentStep =
        pages.isNotEmpty && _stepIndex >= 0 && _stepIndex < pages.length
            ? pages[_stepIndex]
            : null;
    final exercise = lesson != null && currentStep != null
        ? _exerciseFor(lesson, currentStep)
        : null;
    final listeningExercise = exercise != null;
    final exerciseBlocking = exercise != null &&
        currentStep != null &&
        !_continuedExercises.contains(currentStep.id);

    return MainLayout(
      title: lesson?.title ?? 'Lección',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (learning.detailState == LearningViewState.loading && lesson == null)
            Semantics(
              liveRegion: true,
              label: LearningMessages.loadingLesson,
              child: Column(
                children: [
                  const Center(child: CircularProgressIndicator()),
                  const SizedBox(height: AppSpacing.md),
                  Text(LearningMessages.loadingLesson, style: textTheme.bodyLarge),
                ],
              ),
            )
          else if (learning.detailState == LearningViewState.error)
            Semantics(
              liveRegion: true,
              label: LearningMessages.loadLessonError,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AccessibleCard(
                    child: Text(
                      LearningMessages.loadLessonError,
                      style: textTheme.bodyLarge,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AccessibleButton(
                    label: LearningMessages.retry,
                    onPressed: _load,
                  ),
                ],
              ),
            )
          else if (lesson != null) ...[
            const SizedBox(height: AppSpacing.xl),
            PageTitle(lesson.title),
            const SizedBox(height: AppSpacing.sm),
            Text(lesson.description, style: textTheme.bodyLarge),
            const SizedBox(height: AppSpacing.md),
            Text(
              '${LearningMessages.levelPrefix}: ${lesson.levelLabel}',
              style: textTheme.bodyLarge,
            ),
            Text(
              LearningMessages.durationLabel(lesson.estimatedMinutes),
              style: textTheme.bodyMedium,
            ),
            if (pages.isNotEmpty && _indexReady) ...[
              const SizedBox(height: AppSpacing.md),
              LessonProgressView(progress: _progressFor(pages.length)),
            ],
            if (learning.syncMessage != null) ...[
              const SizedBox(height: AppSpacing.md),
              Semantics(
                liveRegion: true,
                label: learning.syncMessage,
                child: AccessibleCard(
                  child: Text(learning.syncMessage!, style: textTheme.bodyLarge),
                ),
              ),
            ],
            if (learning.sessionMessage != null) ...[
              const SizedBox(height: AppSpacing.md),
              Semantics(
                liveRegion: true,
                label: learning.sessionMessage,
                child: AccessibleCard(
                  child: Text(learning.sessionMessage!, style: textTheme.bodyLarge),
                ),
              ),
            ],
            if (_completed) ...[
              const SizedBox(height: AppSpacing.md),
              Semantics(
                liveRegion: true,
                label: LearningMessages.lessonCompletedSemantics,
                child: AccessibleCard(
                  semanticLabel: LearningMessages.lessonCompletedSemantics,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        LearningMessages.lessonCompleted,
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        LearningMessages.lessonCompletedBody,
                        style: textTheme.bodyLarge,
                      ),
                      Text(
                        LearningMessages.lessonCompletedPraise,
                        style: textTheme.bodyLarge,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        LearningMessages.progressSteps(
                          _progressFor(pages.length).completedCount,
                          pages.length,
                        ),
                        style: textTheme.bodyLarge,
                      ),
                      Text(
                        LearningMessages.progressPercent(
                          _progressFor(pages.length).percent,
                        ),
                        style: textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              AccessibleButton(
                icon: Icons.menu_book,
                label: LearningMessages.backToLessons,
                semanticHint: 'Vuelve al listado de lecciones',
                onPressed: _backToLessons,
              ),
            ] else ...[
            const SizedBox(height: AppSpacing.xl),
            if (pages.isNotEmpty && _indexReady && currentStep != null) ...[
              Semantics(
                liveRegion: true,
                label: LearningMessages.stepOf(_stepIndex + 1, pages.length),
                child: Text(
                  LearningMessages.stepOf(_stepIndex + 1, pages.length),
                  style: textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              if (exercise != null)
                LessonExerciseView(
                  exercise: exercise,
                  selectedOptionId: _selectedOption[currentStep.id],
                  result: _results[currentStep.id],
                  onSelect: (id) => _selectOption(currentStep.id, id),
                  onSubmit: () => _submitExercise(exercise, currentStep.id),
                  onContinue: () => _continueExercise(currentStep.id),
                )
              else
                LessonStepView(step: currentStep),
              const SizedBox(height: AppSpacing.xl),
              if (fallback != null) ...[
                Semantics(
                  liveRegion: true,
                  label: fallback,
                  child: AccessibleCard(
                    child: Text(fallback, style: textTheme.bodyLarge),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              if (_narrationMessage != null) ...[
                Semantics(
                  liveRegion: true,
                  label: _narrationMessage,
                  child: AccessibleCard(
                    child: Text(_narrationMessage!, style: textTheme.bodyLarge),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              AccessibleButton(
                icon: _isNarrating ? Icons.stop : Icons.volume_up,
                label: _isNarrating
                    ? LearningMessages.stopNarrationLabel
                    : listeningExercise
                        ? LearningMessages.listenExerciseLabel
                        : LearningMessages.listenStepLabel,
                semanticLabel: _isNarrating
                    ? LearningMessages.stopNarration
                    : listeningExercise
                        ? LearningMessages.listenExerciseSemantics
                        : LearningMessages.listenStepSemantics,
                semanticHint: _isNarrating
                    ? 'Detiene la narración del paso actual'
                    : listeningExercise
                        ? 'Narra el ejercicio actual'
                        : 'Narra el contenido del paso actual',
                onPressed: _isNarrating ? () => _stopNarration() : _listen,
              ),
              const SizedBox(height: AppSpacing.md),
              AccessibleButton(
                label: LearningMessages.previous,
                variant: AccessibleButtonVariant.secondary,
                semanticLabel: 'Botón ${LearningMessages.previous}',
                onPressed: _isFirst ? null : () => _goTo(_stepIndex - 1),
              ),
              if (!exerciseBlocking) ...[
                const SizedBox(height: AppSpacing.md),
                AccessibleButton(
                  label: _isLast ? LearningMessages.finish : LearningMessages.next,
                  semanticLabel:
                      'Botón ${_isLast ? LearningMessages.finish : LearningMessages.next}',
                  onPressed: _isLast
                      ? _finish
                      : () => _goTo(_stepIndex + 1, completeLeaving: true),
                ),
              ],
            ],
            ],
          ],
        ],
      ),
    );
  }
}
