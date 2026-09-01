import 'package:flutter/material.dart';

import '../../models/board_coord.dart';
import '../../models/chess_board_position.dart';
import 'chess_square.dart';

/// Tablero visual/interactivo 8×8.
/// La legalidad de movimientos la decide [ChessGameController], no este widget.
/// No conoce Stockfish.
///
/// Limitación conocida: las casillas pueden recibir foco (Enter/Espacio),
/// pero la navegación por flechas entre casillas aún no está implementada.
class ChessBoard extends StatefulWidget {
  const ChessBoard({
    super.key,
    required this.position,
    this.onSelectionChanged,
    this.orientationWhiteAtBottom = true,
    this.interactive = true,
  });

  final ChessBoardPosition position;

  /// Notifica cambios de selección visual (origen/destino).
  final ValueChanged<BoardSelection>? onSelectionChanged;

  /// Si es false, negras abajo (solo representación visual).
  final bool orientationWhiteAtBottom;

  /// Si es false, el tablero no acepta toques (p. ej. mientras piensa la IA).
  final bool interactive;

  @override
  State<ChessBoard> createState() => ChessBoardState();
}

class ChessBoardState extends State<ChessBoard> {
  BoardSelection _selection = const BoardSelection();

  BoardSelection get selection => _selection;

  void clearSelection() {
    if (_selection.origin == null && _selection.destination == null) {
      return;
    }
    setState(() => _selection = const BoardSelection());
    widget.onSelectionChanged?.call(_selection);
  }

  void selectSquare(BoardCoord coord) {
    if (!widget.interactive) return;
    setState(() {
      if (_selection.origin == null) {
        _selection = BoardSelection(origin: coord);
      } else if (_selection.destination == null) {
        if (coord == _selection.origin) {
          _selection = const BoardSelection();
        } else {
          _selection = BoardSelection(
            origin: _selection.origin,
            destination: coord,
          );
        }
      } else {
        _selection = BoardSelection(origin: coord);
      }
    });
    widget.onSelectionChanged?.call(_selection);
  }

  /// Útil en tests: seleccionar por notación algebraica.
  void selectAlgebraic(String algebraic) {
    selectSquare(BoardCoord.parse(algebraic));
  }

  @override
  Widget build(BuildContext context) {
    final orientationLabel = widget.orientationWhiteAtBottom
        ? 'orientación blancas abajo'
        : 'orientación negras abajo';

    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final boardSize = side;

        return Semantics(
          label: 'Tablero de ajedrez, $orientationLabel',
          child: SizedBox(
            width: boardSize,
            height: boardSize,
            child: Column(
              children: [
                for (var displayRow = 0; displayRow < 8; displayRow++)
                  Expanded(
                    child: Row(
                      children: [
                        for (var displayCol = 0; displayCol < 8; displayCol++)
                          Expanded(
                            child: Builder(
                              builder: (context) {
                                final rank = widget.orientationWhiteAtBottom
                                    ? 7 - displayRow
                                    : displayRow;
                                final file = widget.orientationWhiteAtBottom
                                    ? displayCol
                                    : 7 - displayCol;
                                final coord =
                                    BoardCoord(file: file, rank: rank);
                                final isOrigin = _selection.origin == coord;
                                final isDestination =
                                    _selection.destination == coord;
                                // "Seleccionada" solo mientras no hay destino.
                                final isSelected = isOrigin &&
                                    _selection.destination == null;

                                return ChessSquare(
                                  coord: coord,
                                  piece: widget.position.pieceAt(coord),
                                  selected: isSelected,
                                  isOrigin: isOrigin,
                                  isDestination: isDestination,
                                  focused: false,
                                  interactive: widget.interactive,
                                  onSelected: selectSquare,
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
