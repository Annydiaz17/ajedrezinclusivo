import 'package:flutter/material.dart';

import '../../core/accessibility/accessibility_controller.dart';
import '../../core/accessibility/accessibility_scope.dart';
import '../../core/accessibility/accessibility_settings.dart';
import '../../core/network/api_client.dart';
import '../../core/theme/app_tokens.dart';
import '../../shared/widgets/accessible_button.dart';
import '../../shared/widgets/accessible_card.dart';
import '../../shared/widgets/accessible_controls.dart';
import '../../shared/widgets/main_layout.dart';
import '../auth/auth_scope.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String? _saveMessage;
  bool _saving = false;

  Future<void> _saveRemote() async {
    final auth = AuthScope.of(context);
    if (!auth.isAuthenticated) return;
    setState(() {
      _saving = true;
      _saveMessage = null;
    });
    try {
      await auth.service.updateAccessibilitySettings(
        AccessibilityScope.of(context).settings,
      );
      if (!mounted) return;
      setState(() => _saveMessage = 'Configuración guardada en tu cuenta.');
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _saveMessage = error.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saveMessage = 'No se pudo guardar la configuración.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AccessibilityScope.of(context);
    final settings = controller.settings;
    final textTheme = Theme.of(context).textTheme;
    final auth = AuthScope.of(context);

    return MainLayout(
      title: 'Configuración',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageTitle('Configuración de accesibilidad'),
          const SizedBox(height: AppSpacing.sm),
          Text(
            auth.isAuthenticated
                ? 'Los cambios se aplican de inmediato. Pulsa guardar para '
                    'sincronizarlos con tu cuenta.'
                : 'Los cambios se aplican de inmediato en este dispositivo. '
                    'Como invitado no se sincronizan con el servidor.',
            style: textTheme.bodyLarge,
          ),
          const SizedBox(height: AppSpacing.xxl),
          _AppearanceSection(controller: controller, settings: settings),
          const SizedBox(height: AppSpacing.xxl),
          _AudioSection(controller: controller, settings: settings),
          const SizedBox(height: AppSpacing.xxl),
          _GameSection(controller: controller, settings: settings),
          if (auth.isAuthenticated) ...[
            const SizedBox(height: AppSpacing.xxl),
            AccessibleButton(
              icon: Icons.save,
              label: 'Guardar en mi cuenta',
              semanticHint: 'Sincroniza la configuración de accesibilidad',
              onPressed: _saving ? null : () { _saveRemote(); },
            ),
            if (_saveMessage != null) ...[
              const SizedBox(height: AppSpacing.md),
              Semantics(
                liveRegion: true,
                label: _saveMessage,
                child: Text(_saveMessage!, style: textTheme.bodyLarge),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _AppearanceSection extends StatelessWidget {
  const _AppearanceSection({
    required this.controller,
    required this.settings,
  });

  final AccessibilityController controller;
  final AccessibilitySettings settings;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Apariencia'),
        const SizedBox(height: AppSpacing.lg),
        Text('Tamaño del texto', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.md),
        for (final option in TextScaleOption.values) ...[
          AccessibleRadioOption<TextScaleOption>(
            value: option,
            groupValue: settings.textScale,
            label: option.label,
            onChanged: controller.setTextScale,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        const SizedBox(height: AppSpacing.lg),
        Text('Contraste', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.md),
        for (final mode in ContrastMode.values) ...[
          AccessibleRadioOption<ContrastMode>(
            value: mode,
            groupValue: settings.contrast,
            label: mode.label,
            onChanged: controller.setContrast,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _AudioSection extends StatelessWidget {
  const _AudioSection({
    required this.controller,
    required this.settings,
  });

  final AccessibilityController controller;
  final AccessibilitySettings settings;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Audio'),
        const SizedBox(height: AppSpacing.lg),
        AccessibleSwitch(
          label: 'Activar asistencia por voz',
          description:
              'Narra automáticamente los movimientos, el turno y el resultado '
              'de la partida.',
          value: settings.voiceEnabled,
          onChanged: controller.setVoiceEnabled,
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Velocidad de voz', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.md),
        for (final speed in VoiceSpeed.values) ...[
          AccessibleRadioOption<VoiceSpeed>(
            value: speed,
            groupValue: settings.voiceSpeed,
            label: speed.label,
            onChanged: controller.setVoiceSpeed,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        const SizedBox(height: AppSpacing.lg),
        Text('Volumen de voz', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          label: 'Volumen de voz: ${settings.voiceVolume} por ciento',
          slider: true,
          value: '${settings.voiceVolume}',
          increasedValue: '${(settings.voiceVolume + 5).clamp(0, 100)}',
          decreasedValue: '${(settings.voiceVolume - 5).clamp(0, 100)}',
          onIncrease: () => controller.setVoiceVolume(settings.voiceVolume + 5),
          onDecrease: () => controller.setVoiceVolume(settings.voiceVolume - 5),
          child: Slider(
            value: settings.voiceVolume.toDouble(),
            min: 0,
            max: 100,
            divisions: 20,
            label: '${settings.voiceVolume}%',
            onChanged: (value) => controller.setVoiceVolume(value.round()),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text('Tono de voz', style: textTheme.titleMedium),
        const SizedBox(height: AppSpacing.md),
        for (final pitch in VoicePitchOption.values) ...[
          AccessibleRadioOption<VoicePitchOption>(
            value: pitch,
            groupValue: settings.voicePitch,
            label: pitch.label,
            onChanged: controller.setVoicePitch,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}

class _GameSection extends StatelessWidget {
  const _GameSection({
    required this.controller,
    required this.settings,
  });

  final AccessibilityController controller;
  final AccessibilitySettings settings;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Juego'),
        const SizedBox(height: AppSpacing.lg),
        AccessibleSwitch(
          label: 'Solicitar confirmación antes de realizar un movimiento',
          description:
              'Cuando el juego esté activo, pedirá confirmación antes de mover.',
          value: settings.confirmMoves,
          onChanged: controller.setConfirmMoves,
        ),
      ],
    );
  }
}
