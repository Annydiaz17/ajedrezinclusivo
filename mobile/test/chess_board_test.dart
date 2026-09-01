import 'package:ajedrez_inclusivo/features/chess/board_selection_panel.dart';
import 'package:ajedrez_inclusivo/features/chess/chess_board.dart';
import 'package:ajedrez_inclusivo/models/board_coord.dart';
import 'package:ajedrez_inclusivo/models/chess_board_position.dart';
import 'package:ajedrez_inclusivo/models/chess_piece.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ChessBoardPosition', () {
    test('posición inicial tiene 16 blancas y 16 negras', () {
      final board = ChessBoardPosition.initial();
      expect(board.countPieces(PieceColor.white), 16);
      expect(board.countPieces(PieceColor.black), 16);
      expect(board.allPieces, hasLength(32));
    });

    test('e1 contiene rey blanco y e8 rey negro', () {
      final board = ChessBoardPosition.initial();
      expect(
        board.pieceAtAlgebraic('e1'),
        const ChessPiece(type: PieceType.king, color: PieceColor.white),
      );
      expect(
        board.pieceAtAlgebraic('e8'),
        const ChessPiece(type: PieceType.king, color: PieceColor.black),
      );
    });

    test('a1 es casilla oscura', () {
      expect(BoardCoord.parse('a1').isLightSquare, isFalse);
      expect(BoardCoord.parse('h1').isLightSquare, isTrue);
    });
  });

  group('ChessBoard widget', () {
    testWidgets('contiene 64 casillas accesibles', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 320,
              height: 320,
              child: ChessBoard(position: ChessBoardPosition.initial()),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(ChessBoard), findsOneWidget);

      var squareCount = 0;
      for (var file = 0; file < 8; file++) {
        for (var rank = 0; rank < 8; rank++) {
          final algebraic = '${String.fromCharCode(97 + file)}${rank + 1}';
          expect(
            find.bySemanticsLabel(RegExp('Casilla $algebraic')),
            findsOneWidget,
          );
          squareCount++;
        }
      }
      expect(squareCount, 64);
    });

    testWidgets('seleccionar e2 actualiza la casilla seleccionada', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      BoardSelection selection = const BoardSelection();
      final boardKey = GlobalKey<ChessBoardState>();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return Column(
                  children: [
                    SizedBox(
                      width: 320,
                      height: 320,
                      child: ChessBoard(
                        key: boardKey,
                        position: ChessBoardPosition.initial(),
                        onSelectionChanged: (value) {
                          setState(() => selection = value);
                        },
                      ),
                    ),
                    BoardSelectionPanel(selection: selection),
                  ],
                );
              },
            ),
          ),
        ),
      );
      await tester.pump();

      boardKey.currentState!.selectAlgebraic('e2');
      await tester.pump();

      expect(selection.origin?.algebraic, 'e2');
      expect(selection.destination, isNull);
      expect(find.text('Casilla seleccionada: e2'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Casilla e2, peón blanco, seleccionada'),
        findsOneWidget,
      );
    });

    testWidgets('seleccionar e2 y e4 muestra origen y destino', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      BoardSelection selection = const BoardSelection();
      final boardKey = GlobalKey<ChessBoardState>();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                return Column(
                  children: [
                    SizedBox(
                      width: 320,
                      height: 320,
                      child: ChessBoard(
                        key: boardKey,
                        position: ChessBoardPosition.initial(),
                        onSelectionChanged: (value) {
                          setState(() => selection = value);
                        },
                      ),
                    ),
                    BoardSelectionPanel(selection: selection),
                  ],
                );
              },
            ),
          ),
        ),
      );
      await tester.pump();

      boardKey.currentState!.selectAlgebraic('e2');
      await tester.pump();
      boardKey.currentState!.selectAlgebraic('e4');
      await tester.pump();

      expect(selection.origin?.algebraic, 'e2');
      expect(selection.destination?.algebraic, 'e4');
      expect(find.text('Origen: e2'), findsOneWidget);
      expect(find.text('Destino: e4'), findsOneWidget);
    });

    testWidgets('Semantics de casillas vacías y con pieza', (tester) async {
      await tester.binding.setSurfaceSize(const Size(400, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 320,
              height: 320,
              child: ChessBoard(position: ChessBoardPosition.initial()),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.bySemanticsLabel('Casilla e1, rey blanco'), findsOneWidget);
      expect(find.bySemanticsLabel('Casilla e8, rey negro'), findsOneWidget);
      expect(find.bySemanticsLabel('Casilla e4, vacía'), findsOneWidget);
    });
  });
}
