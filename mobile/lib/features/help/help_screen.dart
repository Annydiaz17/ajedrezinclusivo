import 'package:flutter/material.dart';

import '../../core/theme/app_tokens.dart';
import '../../shared/widgets/accessible_card.dart';
import '../../shared/widgets/main_layout.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const List<String> _voiceExamples = [
    'Jugar partida',
    'Peón de e2 a e4',
    'Repetir',
    'Ayuda',
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return MainLayout(
      title: 'Ayuda',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PageTitle('Ayuda'),
          const SizedBox(height: AppSpacing.xxl),
          const _HelpSection(
            title: '¿Cómo comenzar una partida?',
            body:
                'En la pantalla de inicio elige Nueva partida. Selecciona el '
                'color y la dificultad, y pulsa Comenzar partida.',
          ),
          const SizedBox(height: AppSpacing.xl),
          const _HelpSection(
            title: '¿Cómo se juega al ajedrez?',
            body:
                'Dos bandos alternan movimientos. Cada pieza tiene reglas '
                'propias. El objetivo es dar jaque mate al rey contrario. '
                'Consulta la sección Aprender para conocer las piezas.',
          ),
          const SizedBox(height: AppSpacing.xl),
          const _HelpSection(
            title: '¿Cómo funciona el control por voz?',
            body:
                'En la partida puedes dictar movimientos con el micrófono y '
                'escuchar la narración. Usa Hablar movimiento y Activar voz. '
                'La velocidad, el volumen y el tono se ajustan en Configuración.',
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionTitle('¿Qué comandos de voz tiene la aplicación?'),
          const SizedBox(height: AppSpacing.md),
          AccessibleCard(
            semanticLabel: 'Ejemplos de comandos de voz',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ejemplos:',
                  style: textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                for (final example in _voiceExamples) ...[
                  Semantics(
                    label: 'Ejemplo de comando: $example',
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Text(
                        '“$example”',
                        style: textTheme.bodyLarge,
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

class _HelpSection extends StatelessWidget {
  const _HelpSection({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(title),
        const SizedBox(height: AppSpacing.md),
        AccessibleCard(
          semanticLabel: '$title. $body',
          child: Text(body, style: textTheme.bodyLarge),
        ),
      ],
    );
  }
}
