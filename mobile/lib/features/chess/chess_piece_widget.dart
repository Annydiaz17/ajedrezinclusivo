import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../models/chess_piece.dart';

/// Pieza del tablero: figura Unicode, no letras.
class ChessPieceWidget extends StatelessWidget {
  const ChessPieceWidget({
    super.key,
    required this.piece,
    required this.size,
  });

  final ChessPiece piece;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isWhite = piece.color == PieceColor.white;
    final fill = isWhite ? palette.surface : palette.ink;
    final ink = isWhite ? palette.ink : palette.onAccent;
    final borderWidth = palette.cardBorderWidth + (isWhite ? 1 : 0);

    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            border: Border.all(color: palette.ink, width: borderWidth),
          ),
          child: Center(
            child: Text(
              piece.figurine,
              style: TextStyle(
                color: ink,
                fontSize: size * 0.62,
                fontWeight: FontWeight.w400,
                height: 1,
                fontFamilyFallback: const [
                  'Noto Sans Symbols 2',
                  'Segoe UI Symbol',
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
