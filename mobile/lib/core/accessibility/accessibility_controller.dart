import 'package:flutter/foundation.dart';

import 'accessibility_settings.dart';

/// Estado global de accesibilidad (local; se sincroniza con el servidor al iniciar sesión).
class AccessibilityController extends ChangeNotifier {
  AccessibilityController([AccessibilitySettings? initial])
      : _settings = initial ?? const AccessibilitySettings();

  AccessibilitySettings _settings;

  AccessibilitySettings get settings => _settings;

  void update(AccessibilitySettings Function(AccessibilitySettings) updater) {
    _settings = updater(_settings);
    notifyListeners();
  }

  void setTextScale(TextScaleOption value) {
    update((s) => s.copyWith(textScale: value));
  }

  void setContrast(ContrastMode value) {
    update((s) => s.copyWith(contrast: value));
  }

  void setVoiceEnabled(bool value) {
    update((s) => s.copyWith(voiceEnabled: value));
  }

  void setVoiceSpeed(VoiceSpeed value) {
    update((s) => s.copyWith(voiceSpeed: value));
  }

  void setVoiceVolume(int value) {
    final clamped = value.clamp(0, 100);
    update((s) => s.copyWith(voiceVolume: clamped));
  }

  void setVoicePitch(VoicePitchOption value) {
    update((s) => s.copyWith(voicePitch: value));
  }

  void setConfirmMoves(bool value) {
    update((s) => s.copyWith(confirmMoves: value));
  }

  void applyRemote(AccessibilitySettings settings) {
    _settings = settings;
    notifyListeners();
  }
}
