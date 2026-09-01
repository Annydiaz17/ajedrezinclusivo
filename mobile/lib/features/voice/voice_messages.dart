/// Mensajes visibles y accesibles del flujo de voz.
class VoiceMessages {
  VoiceMessages._();

  static const permissionDenied =
      'Necesitamos permiso para usar el micrófono. Puedes activarlo desde la configuración del dispositivo.';

  static const listening = 'Escuchando...';
  static const listeningA11y = 'Escuchando movimiento.';
  static const stopListeningLabel = 'Detener escucha';
  static const speakMoveLabel = 'Hablar movimiento';

  static const noSpeech =
      'No escuché ningún movimiento. Inténtalo nuevamente.';

  static const unidentified =
      'No pude identificar un movimiento. Di la casilla de origen y la casilla de destino.';

  static const ambiguous =
      'No pude identificar con seguridad el movimiento. Di la casilla de origen y la casilla de destino.';

  static const illegal = 'Ese movimiento no es válido.';
  static const computerTurn = 'Ahora es el turno de la computadora.';
  static const notUnderstood = 'No pude entender el movimiento.';
  static const unavailable =
      'El reconocimiento de voz no está disponible en este dispositivo.';
  static const microphoneUnavailable =
      'El micrófono no está disponible. Inténtalo nuevamente.';
  static const initializing = 'Preparando el micrófono...';
  static const sayYesToConfirm =
      'Di sí para confirmar el movimiento, o no para cancelar.';

  static const executedComputerTurn =
      'Movimiento realizado. Es el turno de la computadora.';

  static String recognized(String text) => 'Texto reconocido:\n"$text"';

  static String understood(String description) =>
      'Entendí: $description. ¿Confirmas el movimiento?';

  static String understoodA11y(String description) => 'Entendí: $description.';

  static String confirmA11y(String from, String to) =>
      '¿Confirmas el movimiento de $from a $to?';
}
