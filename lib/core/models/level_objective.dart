import 'tile.dart';

/// The kinds of goals a level can set. Phase 1 ships [collectColor] and
/// [reachScore]; the rest are modeled now so level JSON can grow without
/// touching the engine.
enum ObjectiveKind {
  collectColor, // clear N tiles of a given color
  clearObstacle, // clear all of an obstacle type
  collectFromGenerator, // collect N items from a generator (e.g. mailbox)
  bringDown, // bring collectibles to the bottom row
  reachScore, // reach a target score within the move limit
}

/// A single level goal with live progress tracking.
class LevelObjective {
  final ObjectiveKind kind;

  /// Target color for [collectColor].
  final TileColor? color;

  /// Target obstacle for [clearObstacle] / [collectFromGenerator].
  final ObstacleType? obstacle;

  /// How many units are required.
  final int target;

  int progress;

  LevelObjective({
    required this.kind,
    required this.target,
    this.color,
    this.obstacle,
    this.progress = 0,
  });

  bool get isComplete => progress >= target;

  int get remaining => (target - progress).clamp(0, target);

  void add(int amount) => progress += amount;

  factory LevelObjective.fromJson(Map<String, dynamic> json) {
    final kind = ObjectiveKind.values.byName(json['type'] as String);
    return LevelObjective(
      kind: kind,
      target: (json['count'] ?? json['score'] ?? 0) as int,
      color: json['color'] != null
          ? TileColor.values.byName(json['color'] as String)
          : null,
      obstacle: json['obstacle'] != null
          ? ObstacleType.values.byName(json['obstacle'] as String)
          : null,
    );
  }

  LevelObjective copy() => LevelObjective(
        kind: kind,
        target: target,
        color: color,
        obstacle: obstacle,
        progress: progress,
      );
}
