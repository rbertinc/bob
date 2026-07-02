import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:royal_match_clone/core/engine/gravity.dart';
import 'package:royal_match_clone/core/models/tile.dart';

import 'helpers.dart';

void main() {
  group('Gravity', () {
    test('tiles fall to the bottom preserving relative order', () {
      final g = gridFromRows(['c', '.', 'l', '.']); // single column
      Gravity.applyAndRefill(g, rng: Random(1));
      // Originals fall to the bottom: leaf was below crown, stays below it.
      expect(g.at(3, 0).color, TileColor.leaf);
      expect(g.at(2, 0).color, TileColor.crown);
      // The top is refilled — no empty playable cells remain.
      expect(g.at(0, 0).isEmpty, isFalse);
      expect(g.at(1, 0).isEmpty, isFalse);
    });

    test('refill leaves no empty non-blocked cells', () {
      final g = gridFromRows([
        '. . .',
        'c . s',
        '. l .',
      ]);
      Gravity.applyAndRefill(g, rng: Random(7));
      for (var r = 0; r < g.height; r++) {
        for (var c = 0; c < g.width; c++) {
          expect(g.at(r, c).isEmpty, isFalse, reason: 'cell ($r,$c) should be filled');
        }
      }
    });

    test('blocked cells act as a floor — tiles do not pass through', () {
      // Column: crown on top, a blocked hole, empty below.
      final g = gridFromRows(['c', 'X', '.']);
      Gravity.applyAndRefill(g, rng: Random(3));
      expect(g.at(1, 0).blocked, isTrue);
      // The crown cannot fall past the blocked cell; it stays in the top segment.
      expect(g.at(0, 0).color, TileColor.crown);
      // The segment below the floor gets its own fresh tile.
      expect(g.at(2, 0).isEmpty, isFalse);
    });
  });
}
