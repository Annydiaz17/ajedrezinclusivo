import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_theme.dart';
import '../../models/board_coord.dart';
import '../../models/chess_piece.dart';
import 'chess_piece_widget.dart';

/// Casilla individual del tablero.
///
/// Preparada para foco (Focus). La navegación completa por flechas/Tab
/// queda pendiente para una fase posterior.
class ChessSquare extends StatelessWidget {
  const ChessSquare({
    super.key,
    required this.coord,
    required this.piece,
    required this.selected,
    required this.isOrigin,
    required this.isDestination,
    required this.focused,
    required this.onSelected,
    this.interactive = true,
  });

  final BoardCoord coord;
  final ChessPiece? piece;
  final bool selected;
  final bool isOrigin;
  final bool isDestination;
  final bool focused;
  final bool interactive;
  final ValueChanged<BoardCoord> onSelected;

  String get semanticsLabel {
    final buffer = StringBuffer('Casilla ${coord.algebraic}');
    if (piece == null) {
      buffer.write(', vacía');
    } else {
      buffer.write(', ${piece!.accessibilityLabel}');
    }
    if (isDestination) {
      buffer.write(', destino');
    } else if (isOrigin && !selected) {
      buffer.write(', origen');
    } else if (selected || isOrigin) {
      buffer.write(', seleccionada');
    }
    return buffer.toString();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isLight = coord.isLightSquare;

    final Color baseColor;
    if (palette.cardBorderWidth >= 3) {
      // Alto contraste: blanco / negro puro.
      baseColor = isLight ? Colors.white : const Color(0xFF2A2A2A);
    } else {
      baseColor = isLight
          ? const Color(0xFFE8F0EA)
          : const Color(0xFF6B8F71);
    }

    Color overlay = Colors.transparent;
    if (isOrigin) {
      overlay = palette.focus.withValues(alpha: 0.45);
    } else if (isDestination) {
      overlay = palette.accent.withValues(alpha: 0.35);
    } else if (selected) {
      overlay = palette.focus.withValues(alpha: 0.35);
    }

    final showEmphasis = selected || isOrigin || isDestination || focused;
    final borderColor = showEmphasis ? palette.selectedBorder : palette.border;
    final borderWidth = showEmphasis
        ? palette.cardBorderWidth + 1.5
        : (palette.cardBorderWidth > 2 ? 1.0 : 0.5);

    return Semantics(
      button: true,
      selected: selected || isOrigin || isDestination,
      label: semanticsLabel,
      excludeSemantics: true,
      enabled: interactive,
      child: FocusableActionDetector(
        // Foco preparado; acciones de flechas se añadirán más adelante.
        onShowFocusHighlight: (_) {},
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              if (interactive) onSelected(coord);
              return null;
            },
          ),
        },
        child: Builder(
          builder: (context) {
            final hasFocus = Focus.of(context).hasFocus;
            final showEmphasis =
                selected || isOrigin || isDestination || focused || hasFocus;
            return Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: interactive ? () => onSelected(coord) : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  decoration: BoxDecoration(
                    color: Color.alphaBlend(overlay, baseColor),
                    border: Border.all(
                      color: showEmphasis
                          ? borderColor
                          : borderColor.withValues(alpha: 0.35),
                      width: (focused || hasFocus)
                          ? borderWidth + 1
                          : borderWidth,
                    ),
                  ),
                  child: Stack(
                    children: [
                      if (piece != null)
                        Center(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final pieceSize =
                                  constraints.biggest.shortestSide * 0.72;
                              return ChessPieceWidget(
                                piece: piece!,
                                size: pieceSize,
                              );
                            },
                          ),
                        ),
                      if (isOrigin || isDestination)
                        Positioned(
                          top: 2,
                          right: 2,
                          child: ExcludeSemantics(
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: isOrigin
                                    ? palette.focus
                                    : palette.accent,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: palette.ink,
                                  width: 1,
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (focused || hasFocus)
                        Positioned(
                          left: 2,
                          bottom: 2,
                          child: ExcludeSemantics(
                            child: Icon(
                              Icons.keyboard_arrow_up,
                              size: 12,
                              color: palette.ink,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
