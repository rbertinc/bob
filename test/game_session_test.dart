import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:royal_match_clone/core/engine/game_session.dart';
import 'package:royal_match_clone/core/models/level.dart';
import 'package:royal_match_clone/core/models/level_objective.dart';
import 'package:royal_match_clone/core/models/tile.dart';

import 'helpers.dart';

Level _level({required int moves, required int target}) => Level(
      id: 1,
      width: 3,
      height: 3,
      moves: moves,
      objectives: [
        LevelObjective(
            kind: ObjectiveKind.collectColor,
            color: TileColor.crown,
            target: target),
      ],
      twoStarScore: 0,
      threeStarScore: 0,
      layout: const [],
    );

// Swapping (0,0) and (0,1) lines up three crowns in column 0.
List<String> get _winningBoard => const [
      'b c s',
      'c l s',
      'c s l',
    ];

void main() {
  group('GameSession', () {
    test('a valid swap consumes exactly one move', () {
      final session = GameSession.withGrid(
          _level(moves: 5, target: 100), gridFromRows(_winningBoard),
          rng: Random(1));
      final result = session.swap(0, 0, 0, 1);
      expect(result.valid, isTrue);
      expect(session.movesLeft, 4);
      expect(session.score, greaterThan(0));
    });

    test('an illegal swap does not consume a move', () {
      final session = GameSession.withGrid(
        _level(moves: 5, target: 100),
        gridFromRows(const [
          'c b s',
          'b c l',
          's l c',
        ]),
        rng: Random(1),
      );
      final result = session.swap(0, 0, 0, 1);
      expect(result.valid, isFalse);
      expect(session.movesLeft, 5);
      expect(session.status, SessionStatus.playing);
    });

    test('meeting the objective wins the level', () {
      final session = GameSession.withGrid(
          _level(moves: 5, target: 3), gridFromRows(_winningBoard),
          rng: Random(1));
      session.swap(0, 0, 0, 1);
      expect(session.status, SessionStatus.won);
      expect(session.stars, greaterThanOrEqualTo(1));
    });

    test('running out of moves without the objective loses', () {
      final session = GameSession.withGrid(
          _level(moves: 1, target: 100), gridFromRows(_winningBoard),
          rng: Random(1));
      session.swap(0, 0, 0, 1);
      expect(session.movesLeft, 0);
      expect(session.status, SessionStatus.lost);
    });

    test('granting moves on continue resumes play', () {
      final session = GameSession.withGrid(
          _level(moves: 1, target: 100), gridFromRows(_winningBoard),
          rng: Random(1));
      session.swap(0, 0, 0, 1);
      expect(session.status, SessionStatus.lost);
      session.grantMoves(5);
      expect(session.status, SessionStatus.playing);
      expect(session.movesLeft, 5);
    });
  });
}
