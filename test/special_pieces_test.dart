import 'package:flutter_test/flutter_test.dart';
import 'package:royal_match_clone/core/engine/special_pieces.dart';
import 'package:royal_match_clone/core/models/tile.dart';

import 'helpers.dart';

void main() {
  group('SpecialPieces.activation', () {
    test('horizontal rocket clears its whole row', () {
      final g = gridFromRows([
        'c b s l',
        'c b s l',
        'c b s l',
      ]);
      g.at(1, 1).special = SpecialType.rocketH;
      final cells = SpecialPieces.activation(g, 1, 1);
      expect(cells.length, g.width);
      expect(cells.every((cell) => cell.row == 1), isTrue);
    });

    test('vertical rocket clears its whole column', () {
      final g = gridFromRows([
        'c b s l',
        'c b s l',
        'c b s l',
      ]);
      g.at(0, 2).special = SpecialType.rocketV;
      final cells = SpecialPieces.activation(g, 0, 2);
      expect(cells.length, g.height);
      expect(cells.every((cell) => cell.col == 2), isTrue);
    });

    test('TNT clears a 2-tile radius (clamped to the board)', () {
      final g = gridFromRows([
        'c c c c c',
        'c c c c c',
        'c c c c c',
        'c c c c c',
        'c c c c c',
      ]);
      g.at(2, 2).special = SpecialType.tnt;
      final cells = SpecialPieces.activation(g, 2, 2);
      // 5x5 area fully inside the board.
      expect(cells.length, 25);
    });

    test('light ball removes every tile of the most common color', () {
      final g = gridFromRows([
        'c c c',
        'c b s',
        'l b s',
      ]);
      g.at(0, 0).special = SpecialType.lightBall;
      final cells = SpecialPieces.activation(g, 0, 0);
      // Crown is the most common (4 of them, including the light ball's cell).
      expect(cells.length, 4);
    });
  });
}
