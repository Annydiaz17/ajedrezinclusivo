import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../models/chess_tutor_context.dart';
import '../../../shared/widgets/accessible_button.dart';
import '../../../shared/widgets/accessible_card.dart';
import '../../../shared/widgets/accessible_text_field.dart';
import '../../voice/services/speech_output_service.dart';
import '../services/chess_tutor_service.dart';

class ChessTutorPanel extends StatefulWidget {
  const ChessTutorPanel({
    super.key,
    required this.service,
    required this.output,
    required this.buildContext,
  });

  final ChessTutorService service;
  final SpeechOutputService output;
  final ChessTutorContext Function(String question) buildContext;

  @override
  State<ChessTutorPanel> createState() => _ChessTutorPanelState();
}

class _ChessTutorPanelState extends State<ChessTutorPanel> {
  final TextEditingController _question = TextEditingController();

  @override
  void initState() {
    super.initState();
    widget.service.addListener(_onServiceChanged);
  }

  @override
  void didUpdateWidget(ChessTutorPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.service, widget.service)) {
      oldWidget.service.removeListener(_onServiceChanged);
      widget.service.addListener(_onServiceChanged);
    }
  }

  @override
  void dispose() {
    widget.service.removeListener(_onServiceChanged);
    _question.dispose();
    super.dispose();
  }

  void _onServiceChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _ask() async {
    final context = widget.buildContext(_question.text);
    await widget.service.ask(context);
  }

  Future<void> _listen() async {
    final answer = widget.service.answer;
    if (answer == null || answer.isEmpty) return;

    final wasEnabled = widget.output.isEnabled;
    widget.output.setEnabled(true);
    try {
      if (widget.output.lastSpoken == answer) {
        await widget.output.repeatLast();
      } else {
        await widget.output.speak(answer, priority: SpeechPriority.high);
      }
    } finally {
      if (!wasEnabled) {
        widget.output.setEnabled(false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final service = widget.service;
    final status = service.isLoading
        ? 'El entrenador está pensando...'
        : service.errorMessage ??
            (service.answer == null
                ? 'Escribe una pregunta para el entrenador de ajedrez.'
                : 'Entrenador: ${service.answer}');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Entrenador', style: textTheme.titleLarge),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Pregunta conceptos o pide una explicación. El tablero sigue disponible.',
          style: textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.md),
        AccessibleTextField(
          controller: _question,
          label: 'Pregunta para el entrenador',
          hint: 'Por ejemplo: qué es el enroque',
          enabled: !service.isLoading,
          onSubmitted: (_) => _ask(),
        ),
        const SizedBox(height: AppSpacing.md),
        AccessibleButton(
          icon: Icons.school,
          label: 'Preguntar al entrenador',
          semanticLabel: 'Preguntar al entrenador',
          semanticHint: 'Enviar la pregunta al entrenador de ajedrez',
          onPressed: service.isLoading ? null : () { _ask(); },
        ),
        const SizedBox(height: AppSpacing.md),
        Semantics(
          liveRegion: true,
          container: true,
          label: status,
          child: AccessibleCard(
            child: Text(status, style: textTheme.bodyLarge),
          ),
        ),
        if (service.answer != null && service.answer!.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          AccessibleButton(
            icon: Icons.volume_up,
            label: 'Escuchar explicación',
            semanticLabel: 'Escuchar explicación',
            semanticHint: 'Leer la explicación del entrenador en voz alta',
            variant: AccessibleButtonVariant.secondary,
          onPressed: () { _listen(); },
          ),
        ],
      ],
    );
  }
}
