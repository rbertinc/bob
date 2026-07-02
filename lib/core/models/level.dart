import 'dart:math';

import 'grid.dart';
import 'level_objective.dart';
import 'tile.dart';

/// A fully-parsed level: board layout, move limit, objectives, and star
/// thresholds. Built from level JSON (see data/levels/level_xxx.json).
class Level {
  final int id;
  final int width;
  final int height;
  final int moves;
  final List<LevelObjective> objectives;

  /// Score thresholds for the 2nd and 3rd stars.
  final int twoStarScore;
  final int threeStarScore;

  /// Raw layout characters per cell (row-major), used to seed obstacles/holes.
  final List<List<String>> layout;

  Level({
    required this.id,
    required this.width,
    required this.height,
    required this.moves,
    required this.objectives,
    required this.twoStarScore,
    required this.threeStarScore,
    required this.layout,
  });

  factory Level.fromJson(Map<String, dynamic> json) {
    final layoutRows = (json['layout'] as List?)
            ?.map((row) => (row as String).trim().split(RegExp(r'\s+')))
            .toList() ??
        const <List<String>>[];
    final stars = (json['stars'] as Map?) ?? const {};
    return Level(
      id: json['id'] as int,
      width: json['width'] as int,
      height: json['height'] as int,
      moves: json['moves'] as int,
      objectives: ((json['objectives'] as List?) ?? const [])
          .map((o) => LevelObjective.fromJson(o as Map<String, dynamic>))
          .toList(),
      twoStarScore: (stars['two'] ?? 0) as int,
      threeStarScore: (stars['three'] ?? 0) as int,
      layout: layoutRows,
    );
  }

  /// Number of stars earned for a final [score] (1 = cleared).
  int starsForScore(int score) {
    if (threeStarScore > 0 && score >= threeStarScore) return 3;
    if (twoStarScore > 0 && score >= twoStarScore) return 2;
    return 1;
  }

  /// Builds the initial board, seeding obstacles/holes from the layout and
  /// filling normal cells with random colors. A layout shorter than the board
  /// (or empty) just yields an all-normal board.
  Grid buildGrid({int? seed}) {
    final g = Grid.random(width, height, rng: seed != null ? Random(seed) : null);
    for (var r = 0; r < layout.length && r < height; r++) {
      final row = layout[r];
      for (var c = 0; c < row.length && c < width; c++) {
        final code = row[c];
        // Obstacles are modeled as colorless blockers for the MVP: they occupy
        // a cell, are ignored by match detection, stay static under gravity, and
        // are damaged by adjacent matches. Richer (upper/lower-layer) semantics
        // are deferred to Phase 3.
        switch (code) {
          case 'X':
            g.set(r, c, Tile.blocked());
          case 'b':
            g.set(r, c, Tile(obstacle: ObstacleType.box, obstacleHealth: 1));
          case 'g':
            g.set(r, c, Tile(obstacle: ObstacleType.grass, obstacleHealth: 1));
          case 'k':
            g.set(r, c, Tile(obstacle: ObstacleType.cupboard, obstacleHealth: 8));
          case 'm':
            g.set(r, c, Tile(obstacle: ObstacleType.mailbox, obstacleHealth: 999));
          case 'e':
            g.set(r, c, Tile(obstacle: ObstacleType.royalEgg, obstacleHealth: 1));
          case '.':
          default:
            break; // normal random tile already there
        }
      }
    }
    return g;
  }
}
