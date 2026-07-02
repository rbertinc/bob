import 'package:flutter_test/flutter_test.dart';
import 'package:royal_match_clone/core/models/level.dart';
import 'package:royal_match_clone/core/models/level_objective.dart';
import 'package:royal_match_clone/core/models/tile.dart';

void main() {
  group('Level.fromJson', () {
    final json = {
      'id': 12,
      'width': 7,
      'height': 8,
      'moves': 25,
      'colors': ['crown', 'book', 'shield', 'leaf'],
      'objectives': [
        {'type': 'collectColor', 'color': 'crown', 'count': 12},
        {'type': 'clearObstacle', 'obstacle': 'box', 'count': 20},
      ],
      'layout': [
        'X X . . . X X',
        '. . b b b . .',
      ],
      'stars': {'two': 8000, 'three': 15000},
    };

    test('parses scalar fields', () {
      final level = Level.fromJson(json);
      expect(level.id, 12);
      expect(level.width, 7);
      expect(level.height, 8);
      expect(level.moves, 25);
      expect(level.twoStarScore, 8000);
      expect(level.threeStarScore, 15000);
    });

    test('parses objectives with kind/color/obstacle', () {
      final level = Level.fromJson(json);
      expect(level.objectives, hasLength(2));
      expect(level.objectives[0].kind, ObjectiveKind.collectColor);
      expect(level.objectives[0].color, TileColor.crown);
      expect(level.objectives[0].target, 12);
      expect(level.objectives[1].kind, ObjectiveKind.clearObstacle);
      expect(level.objectives[1].obstacle, ObstacleType.box);
      expect(level.objectives[1].target, 20);
    });

    test('star rating maps score to 1..3 stars', () {
      final level = Level.fromJson(json);
      expect(level.starsForScore(0), 1); // cleared
      expect(level.starsForScore(8000), 2);
      expect(level.starsForScore(15000), 3);
      expect(level.starsForScore(999999), 3);
    });

    test('buildGrid seeds blocked holes and obstacles from the layout', () {
      final level = Level.fromJson(json);
      final grid = level.buildGrid(seed: 1);
      expect(grid.at(0, 0).blocked, isTrue); // 'X'
      expect(grid.at(1, 2).obstacle, ObstacleType.box); // 'b'
      // Normal cells get a playable color.
      expect(grid.at(0, 2).color, isNot(TileColor.none));
    });
  });
}
