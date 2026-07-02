import 'package:flutter_test/flutter_test.dart';
import 'package:royal_match_clone/core/engine/match_finder.dart';

import 'helpers.dart';

void main() {
  group('MatchFinder shape classification', () {
    test('three in a row clears with no special', () {
      final g = gridFromRows([
        'c c c b',
        'b s l s',
        'l b s l',
        's l b c',
      ]);
      final groups = MatchFinder.findMatches(g);
      expect(groups.length, 1);
      expect(groups.first.cells.length, 3);
      expect(groups.first.outcome, SpecialOutcome.none);
    });

    test('three in a column is detected', () {
      final g = gridFromRows([
        'c b s',
        'c l b',
        'c s l',
      ]);
      final groups = MatchFinder.findMatches(g);
      expect(groups.length, 1);
      expect(groups.first.cells.length, 3);
    });

    test('four in a row creates a horizontal rocket', () {
      final g = gridFromRows([
        'c c c c',
        'b s l s',
        'l b s l',
        's l b s',
      ]);
      final groups = MatchFinder.findMatches(g);
      expect(groups.single.outcome, SpecialOutcome.rocketH);
    });

    test('four in a column creates a vertical rocket', () {
      final g = gridFromRows([
        'c b s',
        'c l b',
        'c s l',
        'c b s',
      ]);
      final groups = MatchFinder.findMatches(g);
      expect(groups.single.outcome, SpecialOutcome.rocketV);
    });

    test('five in a row creates a light ball', () {
      final g = gridFromRows([
        'c c c c c',
        'b s l s b',
        'l b s l s',
      ]);
      final groups = MatchFinder.findMatches(g);
      expect(groups.single.outcome, SpecialOutcome.lightBall);
    });

    test('L shape creates a TNT', () {
      final g = gridFromRows([
        'c b s l',
        'c b l s',
        'c c c b',
      ]);
      final groups = MatchFinder.findMatches(g);
      expect(groups.single.outcome, SpecialOutcome.tnt);
      // Union of the vertical-3 and horizontal-3 sharing a corner = 5 cells.
      expect(groups.single.cells.length, 5);
    });

    test('T shape creates a TNT', () {
      final g = gridFromRows([
        'c c c b',
        's c l s',
        'b c s l',
      ]);
      final groups = MatchFinder.findMatches(g);
      expect(groups.single.outcome, SpecialOutcome.tnt);
    });

    test('a pure 2x2 square (no run of 3) creates a propeller', () {
      final g = gridFromRows([
        'c c b',
        'c c s',
        'l s l',
      ]);
      final groups = MatchFinder.findMatches(g);
      expect(groups.single.outcome, SpecialOutcome.propeller);
      expect(groups.single.cells.length, 4);
    });

    test('empty board has no matches', () {
      final g = gridFromRows([
        '. . .',
        '. . .',
      ]);
      expect(MatchFinder.findMatches(g), isEmpty);
    });

    test('blocked cells break runs', () {
      final g = gridFromRows([
        'c X c',
        'b s l',
      ]);
      expect(MatchFinder.findMatches(g), isEmpty);
    });

    test('spawn point prefers the player-moved cell', () {
      final g = gridFromRows([
        'c c c c',
        'b s l s',
      ]);
      final groups =
          MatchFinder.findMatches(g, preferredSpawn: (row: 0, col: 2));
      expect(groups.single.spawnAt, (row: 0, col: 2));
    });
  });
}
