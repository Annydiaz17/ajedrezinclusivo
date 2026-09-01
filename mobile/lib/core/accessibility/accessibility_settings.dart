/// Configuración de accesibilidad (local y, con cuenta, sincronizada).
enum TextScaleOption {
  small,
  normal,
  large,
  veryLarge,
}

extension TextScaleOptionX on TextScaleOption {
  String get label => switch (this) {
        TextScaleOption.small => 'Pequeño',
        TextScaleOption.normal => 'Normal',
        TextScaleOption.large => 'Grande',
        TextScaleOption.veryLarge => 'Muy grande',
      };

  /// Factor aplicado al escalado de texto de la app.
  double get factor => switch (this) {
        TextScaleOption.small => 0.90,
        TextScaleOption.normal => 1.0,
        TextScaleOption.large => 1.20,
        TextScaleOption.veryLarge => 1.45,
      };
}

enum ContrastMode { normal, high }

extension ContrastModeX on ContrastMode {
  String get label => switch (this) {
        ContrastMode.normal => 'Normal',
        ContrastMode.high => 'Alto contraste',
      };
}

enum VoiceSpeed { slow, normal, fast }

extension VoiceSpeedX on VoiceSpeed {
  String get label => switch (this) {
        VoiceSpeed.slow => 'Lenta',
        VoiceSpeed.normal => 'Normal',
        VoiceSpeed.fast => 'Rápida',
      };

  /// Velocidad para `flutter_tts` (`0.0`–`1.0`).
  double get speechRate => switch (this) {
        VoiceSpeed.slow => 0.30,
        VoiceSpeed.normal => 0.50,
        VoiceSpeed.fast => 0.75,
      };
}

enum VoicePitchOption { low, normal, high }

extension VoicePitchOptionX on VoicePitchOption {
  String get label => switch (this) {
        VoicePitchOption.low => 'Grave',
        VoicePitchOption.normal => 'Normal',
        VoicePitchOption.high => 'Agudo',
      };

  /// Tono para `flutter_tts` (`0.5`–`2.0`).
  double get pitch => switch (this) {
        VoicePitchOption.low => 0.70,
        VoicePitchOption.normal => 1.0,
        VoicePitchOption.high => 1.30,
      };
}

class AccessibilitySettings {
  const AccessibilitySettings({
    this.textScale = TextScaleOption.normal,
    this.contrast = ContrastMode.normal,
    this.voiceEnabled = false,
    this.voiceSpeed = VoiceSpeed.normal,
    this.voiceVolume = 80,
    this.voicePitch = VoicePitchOption.normal,
    this.confirmMoves = true,
  });

  final TextScaleOption textScale;
  final ContrastMode contrast;
  final bool voiceEnabled;
  final VoiceSpeed voiceSpeed;
  final int voiceVolume;
  final VoicePitchOption voicePitch;
  final bool confirmMoves;

  bool get highContrast => contrast == ContrastMode.high;

  factory AccessibilitySettings.fromApi(Map<String, dynamic> json) {
    return AccessibilitySettings(
      textScale: _scaleFromFactor(json['textScale']),
      contrast: json['highContrast'] == true
          ? ContrastMode.high
          : ContrastMode.normal,
      voiceEnabled: json['voiceEnabled'] == true,
      voiceSpeed: _speedFromRate(json['voiceSpeed']),
      voiceVolume: _volumeFromApi(json['voiceVolume']),
      voicePitch: _pitchFromValue(json['voicePitch']),
      confirmMoves: json['confirmMoves'] != false,
    );
  }

  Map<String, dynamic> toApi() {
    return {
      'textScale': textScale.factor,
      'highContrast': highContrast,
      'voiceEnabled': voiceEnabled,
      'voiceSpeed': voiceSpeed.speechRate,
      'confirmMoves': confirmMoves,
      'voiceVolume': voiceVolume,
      'voicePitch': voicePitch.pitch,
    };
  }

  static TextScaleOption _scaleFromFactor(Object? value) {
    final factor = value is num ? value.toDouble() : 1.0;
    if (factor <= 0.95) return TextScaleOption.small;
    if (factor >= 1.32) return TextScaleOption.veryLarge;
    if (factor >= 1.1) return TextScaleOption.large;
    return TextScaleOption.normal;
  }

  static VoiceSpeed _speedFromRate(Object? value) {
    final rate = value is num ? value.toDouble() : 0.5;
    if (rate < 0.4) return VoiceSpeed.slow;
    if (rate > 0.62) return VoiceSpeed.fast;
    return VoiceSpeed.normal;
  }

  static int _volumeFromApi(Object? value) {
    if (value is! num) return 80;
    final raw = value.toDouble();
    final volume = raw <= 1 ? (raw * 100).round() : raw.round();
    return volume.clamp(0, 100);
  }

  static VoicePitchOption _pitchFromValue(Object? value) {
    final pitch = value is num ? value.toDouble() : 1.0;
    if (pitch < 0.85) return VoicePitchOption.low;
    if (pitch > 1.15) return VoicePitchOption.high;
    return VoicePitchOption.normal;
  }

  AccessibilitySettings copyWith({
    TextScaleOption? textScale,
    ContrastMode? contrast,
    bool? voiceEnabled,
    VoiceSpeed? voiceSpeed,
    int? voiceVolume,
    VoicePitchOption? voicePitch,
    bool? confirmMoves,
  }) {
    return AccessibilitySettings(
      textScale: textScale ?? this.textScale,
      contrast: contrast ?? this.contrast,
      voiceEnabled: voiceEnabled ?? this.voiceEnabled,
      voiceSpeed: voiceSpeed ?? this.voiceSpeed,
      voiceVolume: voiceVolume ?? this.voiceVolume,
      voicePitch: voicePitch ?? this.voicePitch,
      confirmMoves: confirmMoves ?? this.confirmMoves,
    );
  }
}
