import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../shared/widgets/accessible_button.dart';
import '../../../shared/widgets/accessible_card.dart';
import '../voice_messages.dart';
import '../services/voice_move_controller.dart';

class VoiceControlPanel extends StatelessWidget {
  const VoiceControlPanel({
    super.key,
    required this.controller,
    required this.onSpeakPressed,
  });

  final VoiceMoveController controller;
  final VoidCallback onSpeakPressed;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final palette = context.palette;
    final listening = controller.isListening;
    final awaiting = controller.awaitingConfirmation;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Control por voz', style: textTheme.titleLarge),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          liveRegion: true,
          container: true,
          label: controller.accessibilityAnnouncement,
          child: AccessibleCard(
            selected: listening || awaiting,
            semanticLabel: controller.accessibilityAnnouncement.isEmpty
                ? 'Control por voz'
                : controller.accessibilityAnnouncement,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  awaiting
                      ? '${VoiceMessages.understood(controller.pendingCommand!.spokenDescription)} ${VoiceMessages.sayYesToConfirm}'
                      : listening
                          ? VoiceMessages.listening
                          : controller.message.isEmpty
                              ? 'Dicta la casilla de origen y la casilla de destino.'
                              : controller.message,
                  style: textTheme.bodyLarge?.copyWith(
                    color: palette.ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (controller.recognizedText != null &&
                    controller.recognizedText!.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    VoiceMessages.recognized(controller.recognizedText!),
                    style: textTheme.bodyMedium,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        AccessibleButton(
          icon: listening ? Icons.stop : Icons.mic,
          label: controller.buttonLabel,
          semanticLabel: controller.buttonSemanticLabel,
          semanticHint: controller.buttonSemanticHint,
          onPressed: onSpeakPressed,
        ),
        if (awaiting) ...[
          const SizedBox(height: AppSpacing.md),
          AccessibleButton(
            label: 'Confirmar',
            semanticLabel: 'Confirmar movimiento',
            semanticHint: controller.pendingCommand == null
                ? 'Confirma el movimiento dictado'
                : VoiceMessages.confirmA11y(
                    controller.pendingCommand!.from ?? '',
                    controller.pendingCommand!.to ?? '',
                  ),
            onPressed: controller.confirmPending,
          ),
          const SizedBox(height: AppSpacing.sm),
          AccessibleButton(
            label: 'Cancelar',
            variant: AccessibleButtonVariant.secondary,
            semanticLabel: 'Cancelar movimiento',
            semanticHint: 'Descarta el movimiento dictado',
            onPressed: controller.cancelPending,
          ),
        ],
      ],
    );
  }
}
