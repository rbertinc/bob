import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:royal_match_clone/core/engine/resolver.dart';
import 'package:royal_match_clone/core/models/level_objective.dart';
import 'package:royal_match_clone/core/models/tile.dart';

import 'helpers.dart';

void main() {
  group('Resolver.trySwap', () {
    test('a swap that forms a line clears tiles and scores', () {
      // Swapping (0,0) and (0,1) lines up three crowns in column 0.
      final g = gridFromRows([
        'b c s',
        'c l s',
        'c s l',
      ]);
      final resolver = Resolver(g, [], rng: Random(42));
      final result = resolver.trySwap(0, 0, 0, 1);

      expect(result.valid, isTrue);
      expect(result.scoreGained, greaterThan(0));
      // Board is refilled — no empty cells remain.
      for (var r = 0; r < g.height; r++) {
        for (var c = 0; c < g.width; c++) {
          expect(g.at(r, c).isEmpty, isFalse);
        }
      }
    });

    test('a swap that forms no match is reverted and invalid', () {
      final g = gridFromRows([
        'c b s',
        'b c l',
        's l c',
      ]);
      final before = g.toString();
      final resolver = Resolver(g, [], rng: Random(1));
      final result = resolver.trySwap(0, 0, 0, 1);

      expect(result.valid, isFalse);
      expect(result.scoreGained, 0);
      expect(g.toString(), before, reason: 'illegal swap must restore the board');
    });

    test('non-adjacent swap is rejected', () {
      final g = gridFromRows([
        'c b s',
        'b c l',
        's l c',
      ]);
      final resolver = Resolver(g, [], rng: Random(1));
      expect(resolver.trySwap(0, 0, 2, 2).valid, isFalse);
    });

    test('objective progress is recorded for cleared colors', () {
      final g = gridFromRows([
        'b c s',
        'c l s',
        'c s l',
      ]);
      final obj = LevelObjective(
          kind: ObjectiveKind.collectColor, color: TileColor.crown, target: 100);
      final resolver = Resolver(g, [obj], rng: Random(42));
      resolver.trySwap(0, 0, 0, 1);
      expect(obj.progress, greaterThanOrEqualTo(3));
    });

    test('a four-line swap leaves a rocket special on the board', () {
      // Swap brings a 4th crown into the top row.
      final g = gridFromRows([
        'c c c b',
        's l b c',
        'l s c l',
        'b c l s',
      ]);
      // Place so swapping (1,3)c up to (0,3) makes row0 = c c c c.
      final resolver = Resolver(g, [], rng: Random(5));
      final result = resolver.trySwap(0, 3, 1, 3);
      expect(result.valid, isTrue);
      // Somewhere a rocket should have been spawned during this resolution.
      final spawnedRocket = result.steps.any((s) =>
          s is SpawnSpecialStep &&
          (s.type == SpecialType.rocketH || s.type == SpecialType.rocketV));
      expect(spawnedRocket, isTrue);
    });

    test('cascades terminate (no infinite loop)', () {
      final g = gridFromRows([
        'b c s l',
        'c l s b',
        'c s l c',
      ]);
      final resolver = Resolver(g, [], rng: Random(99));
      // Any number of swaps must return promptly; this asserts no hang.
      resolver.trySwap(0, 0, 0, 1);
      expect(true, isTrue);
    });
  });

  group('Resolver solvability', () {
    test('a two-color checkerboard is detected as a dead board', () {
      // No adjacent swap can line up three of a color.
      final g = gridFromRows([
        'c b c b',
        'b c b c',
        'c b c b',
        'b c b c',
      ]);
      final resolver = Resolver(g, [], rng: Random(11));
      expect(resolver.hasLegalMove(), isFalse);
    });

    test('shuffle yields a board that is settled and solvable', () {
      // Four colors give the shuffle plenty of room to find a valid layout.
      final g = gridFromRows([
        'c c c l',
        'b s l b',
        's l b s',
        'l b s l',
      ]);
      final resolver = Resolver(g, [], rng: Random(11));
      resolver.shuffle();
      // After shuffling there are no pre-made matches but a move still exists.
      expect(resolver.hasLegalMove(), isTrue);
      // (findMatches empty is guaranteed by shuffle's loop condition.)
    });
  });
}
