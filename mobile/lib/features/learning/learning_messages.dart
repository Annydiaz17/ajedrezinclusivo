/// Mensajes del sistema educativo. Preparados para TTS posterior.
class LearningMessages {
  LearningMessages._();

  static const catalogTitle = 'Aprender ajedrez';
  static const catalogSubtitle = 'Aprende paso a paso y practica a tu ritmo.';
  static const loadingLessons = 'Buscando lecciones...';
  static const emptyLessons = 'No hay lecciones disponibles.';
  static const loadError = 'No pudimos cargar las lecciones.';
  static const retry = 'Reintentar';
  static const start = 'Comenzar';
  static const continueLesson = 'Continuar';
  static const review = 'Repasar';
  static const notStarted = 'Sin comenzar';
  static const inProgress = 'En progreso';
  static const completed = 'Completada';
  static const previous = 'Anterior';
  static const next = 'Siguiente';
  static const finish = 'Finalizar';
  static const lessonCompleted = '¡Lección completada!';
  static const lessonCompletedBody = 'Has terminado esta lección.';
  static const lessonCompletedPraise = 'Buen trabajo.';
  static const lessonCompletedSemantics = 'Lección completada';
  static const backToLessons = 'Volver a las lecciones';
  static const progressTitle = 'Progreso';
  static const saveRequiresAccount =
      'Para guardar tu progreso necesitas iniciar sesión.';
  static const loginToSave = 'Inicia sesión para guardar tu progreso.';
  static const continueWithoutSaving = 'Continuar sin guardar';
  static const guestFinished =
      'Puedes seguir aprendiendo como invitado. Inicia sesión para guardar tu progreso.';
  static const syncFailed =
      'El progreso no se pudo guardar. Lo intentaremos nuevamente.';
  static const syncPending = 'Pendiente de sincronización';
  static const syncOffline = 'Sin conexión';
  static const syncOk = 'Sincronizado';
  static const sessionUnavailable = 'Tu sesión ya no está disponible.';
  static const exerciseTitle = 'Ejercicio';
  static const exerciseUnavailable = 'No disponible todavía';
  static const quizTitle = 'Pregunta';
  static const quizUnavailable = 'No disponible todavía';
  static const exerciseCorrect = 'Correcto';
  static const exerciseIncorrect = 'Respuesta incorrecta';
  static const exerciseInvalidAnswer = 'No se pudo evaluar esa respuesta.';
  static const exerciseSubmit = 'Responder';
  static const exerciseContinue = 'Continuar';
  static const exerciseContinueSemantics = 'Continuar al siguiente paso';
  static const exerciseQuestionSemantics = 'Pregunta del ejercicio';
  static const listenExercise = 'Escuchar ejercicio';
  static const listenExerciseLabel = 'Escuchar ejercicio';
  static const listenExerciseSemantics = 'Escuchar ejercicio';
  static const positionUnavailable = 'No se pudo mostrar la posición.';
  static const loadingLesson = 'Cargando lección...';
  static const loadLessonError = 'No pudimos cargar la lección.';
  static const listenStep = 'Escuchar paso';
  static const listenStepLabel = 'Escuchar paso';
  static const listenStepSemantics = 'Escuchar paso de la lección';
  static const stopNarration = 'Detener narración';
  static const stopNarrationLabel = 'Detener narración';
  static const narrationPlaying = 'Narración del paso en reproducción';
  static const narrationStopped = 'Narración detenida';
  static const voiceDisabled = 'La narración por voz está desactivada.';
  static const narrationFailed = 'No se pudo iniciar la narración.';
  static const levelPrefix = 'Nivel';
  static const minutesSuffix = 'minutos';

  static String durationLabel(int minutes) =>
      'Duración aproximada: $minutes $minutesSuffix';

  static String stepOf(int current, int total) => 'Paso $current de $total';

  static String progressSteps(int completed, int total) =>
      '$completed de $total pasos';

  static String progressPercent(int percent) => '$percent%';

  static String progressSemantics({
    required int percent,
    required int completed,
    required int total,
  }) =>
      'Progreso de la lección: $percent por ciento. '
      '$completed de $total pasos completados';

  static String lessonCardSemantics({
    required String title,
    required String level,
    required String status,
    required String action,
    required int minutes,
  }) =>
      'Lección $title. Nivel $level. $minutes $minutesSuffix. $status. Botón $action.';
}
