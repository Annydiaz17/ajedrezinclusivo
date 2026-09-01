import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/accessible_button.dart';
import '../../../shared/widgets/accessible_card.dart';
import '../services/speech_output_service.dart';

class VoiceOutputPanel extends StatelessWidget {
  const VoiceOutputPanel({
    super.key,
    required this.output,
    required this.voiceEnabled,
    required this.onToggleVoice,
    required this.onRepeat,
  });

  final SpeechOutputService output;
  final bool voiceEnabled;
  final VoidCallback onToggleVoice;
  final VoidCallback onRepeat;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final fallback = output.languageFallbackMessage;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Narración', style: textTheme.titleLarge),
        const SizedBox(height: AppSpacing.md),
        if (fallback != null) ...[
          Semantics(
            liveRegion: true,
            container: true,
            label: fallback,
            child: AccessibleCard(
              semanticLabel: fallback,
              child: Text(fallback, style: textTheme.bodyLarge),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        AccessibleButton(
          icon: voiceEnabled ? Icons.volume_off : Icons.volume_up,
          label: voiceEnabled ? 'Silenciar voz' : 'Activar voz',
          semanticLabel: voiceEnabled ? 'Silenciar voz' : 'Activar voz',
          semanticHint: voiceEnabled
              ? 'Desactiva la narración hablada. El texto permanece visible.'
              : 'Activa la narración hablada de la partida.',
          onPressed: onToggleVoice,
        ),
        const SizedBox(height: AppSpacing.md),
        AccessibleButton(
          icon: Icons.replay,
          label: 'Repetir último mensaje',
          variant: AccessibleButtonVariant.secondary,
          semanticLabel: 'Repetir último mensaje',
          semanticHint: output.lastSpoken == null
              ? 'Todavía no hay un mensaje para repetir'
              : 'Vuelve a narrar: ${output.lastSpoken}',
          onPressed: output.lastSpoken == null ? null : onRepeat,
        ),
      ],
    );
  }
}
