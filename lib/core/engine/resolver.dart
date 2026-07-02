import 'dart:math';

import '../config/game_config.dart';
import '../models/grid.dart';
import '../models/level_objective.dart';
import '../models/tile.dart';
import 'combos.dart';
import 'gravity.dart';
import 'match_finder.dart';
import 'special_pieces.dart';

/// One observable change the renderer animates. The board *state* is always the
/// source of truth; these events only describe how to visualize a transition.
sealed class ResolveStep {
  const ResolveStep();
}

/// Two cells swapped (or swapped back, when [reverted] is true).
class SwapStep extends ResolveStep {
  final ({int row, int col}) a;
  final ({int row, int col}) b;
  final bool reverted;
  const SwapStep(this.a, this.b, {this.reverted = false});
}

/// A set of cells cleared in one CLEARING pass (one cascade step).
class ClearStep extends ResolveStep {
  final Set<({int row, int col})> cells;
  final int comboStep;
  const ClearStep(this.cells, this.comboStep);
}

/// A special piece was created at [at].
class SpawnSpecialStep extends ResolveStep {
  final ({int row, int col}) at;
  final SpecialType type;
  const SpawnSpecialStep(this.at, this.type);
}

/// Gravity + refill happened; the renderer reads the new grid to animate falls.
class SettleStep extends ResolveStep {
  const SettleStep();
}

/// Result of a player action: did anything happen, the ordered steps to play,
/// and points scored.
class ResolveResult {
  final bool valid;
  final List<ResolveStep> steps;
  final int scoreGained;
  const ResolveResult({
    required this.valid,
    required this.steps,
    required this.scoreGained,
  });

  static const ResolveResult invalid =
      ResolveResult(valid: false, steps: [], scoreGained: 0);
}

/// The deterministic match-3 state machine. Operates on a live [Grid] +
/// [objectives], advancing logical state immediately and emitting [ResolveStep]s
/// for the renderer. No Flutter / Flame imports.
class Resolver {
  final Grid grid;
  final List<LevelObjective> objectives;
  final Random rng;

  Resolver(this.grid, this.objectives, {Random? rng}) : rng = rng ?? Random();

  /// Attempts the player's swap of two adjacent cells. Returns an invalid result
  /// if the cells are not adjacent or the swap produces no match (and neither is
  /// a special).
  ResolveResult trySwap(int r1, int c1, int r2, int c2) {
    if (!grid.inBounds(r1, c1) || !grid.inBounds(r2, c2)) {
      return ResolveResult.invalid;
    }
    if (!Grid.areAdjacent(r1, c1, r2, c2)) return ResolveResult.invalid;
    if (grid.isBlocked(r1, c1) || grid.isBlocked(r2, c2)) {
      return ResolveResult.invalid;
    }

    final a = (row: r1, col: c1);
    final b = (row: r2, col: c2);
    final aSpecial = grid.at(r1, c1).isSpecial;
    final bSpecial = grid.at(r2, c2).isSpecial;

    final steps = <ResolveStep>[];
    var score = 0;

    // Special-on-special, or special-on-tile, activates directly on swap.
    if (aSpecial && bSpecial) {
      grid.swap(r1, c1, r2, c2);
      steps.add(SwapStep(a, b));
      final cells = Combos.activate(grid, a, b) ??
          {...SpecialPieces.activation(grid, a.row, a.col), ...SpecialPieces.activation(grid, b.row, b.col)};
      score += _resolveFromCells(grid, cells, steps);
      score += _runCascades(steps);
      return ResolveResult(valid: true, steps: steps, scoreGained: score);
    }

    // Tentative swap, then validate.
    grid.swap(r1, c1, r2, c2);
    final movedSpecial = aSpecial || bSpecial;
    if (movedSpecial) {
      // Activate the special that was swapped onto the board.
      final specialCell = grid.at(r1, c1).isSpecial ? a : b;
      steps.add(SwapStep(a, b));
      final cells = SpecialPieces.activation(grid, specialCell.row, specialCell.col);
      score += _resolveFromCells(grid, cells, steps);
      score += _runCascades(steps);
      return ResolveResult(valid: true, steps: steps, scoreGained: score);
    }

    final matches = MatchFinder.findMatches(grid, preferredSpawn: b);
    if (matches.isEmpty) {
      // Swap back — illegal move.
      grid.swap(r1, c1, r2, c2);
      steps.add(SwapStep(a, b, reverted: true));
      return ResolveResult(valid: false, steps: steps, scoreGained: 0);
    }

    steps.add(SwapStep(a, b));
    score += _applyMatches(grid, matches, steps, comboStep: 0);
    score += _runCascades(steps);
    return ResolveResult(valid: true, steps: steps, scoreGained: score);
  }

  /// Repeatedly applies matches created by cascades until the board settles or
  /// the depth cap is hit (guarding against runaway loops).
  int _runCascades(List<ResolveStep> steps) {
    var score = 0;
    var depth = 1;
    while (depth < GameConfig.maxCascadeDepth) {
      final matches = MatchFinder.findMatches(grid);
      if (matches.isEmpty) break;
      score += _applyMatches(grid, matches, steps, comboStep: depth);
      depth++;
    }
    return score;
  }

  /// Clears matched groups, spawns specials, damages obstacles, awards score and
  /// objective progress, then settles the board.
  int _applyMatches(Grid g, List<MatchGroup> matches, List<ResolveStep> steps,
      {required int comboStep}) {
    final toClear = <({int row, int col})>{};
    final spawns = <({int row, int col}), SpecialType>{};

    for (final group in matches) {
      toClear.addAll(group.cells);
      final special = _outcomeToType(group.outcome);
      if (special != SpecialType.none && group.spawnAt != null) {
        spawns[group.spawnAt!] = special;
      }
    }

    // Specials caught in the match detonate too (chain their effects once).
    final chained = <({int row, int col})>{};
    for (final cell in toClear) {
      if (g.at(cell.row, cell.col).isSpecial && !spawns.containsKey(cell)) {
        chained.addAll(SpecialPieces.activation(g, cell.row, cell.col));
      }
    }
    toClear.addAll(chained);

    final score = _clearCells(g, toClear, spawns, steps, comboStep);
    return score;
  }

  /// Activation-driven clear (used by specials/combos): clears [initial], then
  /// chains any specials within the blast, then settles.
  int _resolveFromCells(
      Grid g, Set<({int row, int col})> initial, List<ResolveStep> steps) {
    final all = <({int row, int col})>{};
    final frontier = [...initial];
    var guard = 0;
    while (frontier.isNotEmpty && guard < GameConfig.maxCascadeDepth * 64) {
      guard++;
      final cell = frontier.removeLast();
      if (!all.add(cell)) continue;
      final t = g.at(cell.row, cell.col);
      if (t.isSpecial) {
        frontier.addAll(SpecialPieces.activation(g, cell.row, cell.col));
      }
    }
    return _clearCells(g, all, const {}, steps, 0);
  }

  /// Removes cells (damaging obstacles instead of clearing when present), spawns
  /// requested specials, records score + objective progress, and settles.
  int _clearCells(
    Grid g,
    Set<({int row, int col})> cells,
    Map<({int row, int col}), SpecialType> spawns,
    List<ResolveStep> steps,
    int comboStep,
  ) {
    if (cells.isEmpty) return 0;

    final actuallyCleared = <({int row, int col})>{};

    // Damage obstacles adjacent to (or on) cleared cells first.
    final obstacleHits = _obstacleHitsFrom(g, cells);

    for (final cell in cells) {
      if (spawns.containsKey(cell)) continue; // becomes a special, not empty
      final t = g.at(cell.row, cell.col);
      if (t.blocked) continue;
      if (t.hasObstacle) {
        // Obstacles on the cell are handled by the obstacle-hit pass.
        continue;
      }
      if (!t.isEmpty) {
        _recordClear(t);
        g.set(cell.row, cell.col, Tile.empty());
        actuallyCleared.add(cell);
      }
    }

    _applyObstacleHits(g, obstacleHits, actuallyCleared);

    // Spawn created specials at their origin cells.
    for (final entry in spawns.entries) {
      final cell = entry.key;
      g.set(cell.row, cell.col, Tile(special: entry.value));
      steps.add(SpawnSpecialStep(cell, entry.value));
    }

    if (actuallyCleared.isEmpty && spawns.isEmpty) return 0;

    steps.add(ClearStep(actuallyCleared, comboStep));

    final score = actuallyCleared.length * GameConfig.scorePerTile +
        comboStep * GameConfig.comboBonusPerStep * actuallyCleared.length;

    // Gravity + refill, then tell the renderer to animate the settle.
    Gravity.applyAndRefill(g, rng: rng);
    steps.add(const SettleStep());

    return score;
  }

  /// Identifies obstacles to damage: any obstacle on a cleared cell, or adjacent
  /// to one (e.g. a box next to a match takes 1 hit).
  Map<({int row, int col}), int> _obstacleHitsFrom(
      Grid g, Set<({int row, int col})> cleared) {
    final hits = <({int row, int col}), int>{};
    const deltas = [(0, 0), (-1, 0), (1, 0), (0, -1), (0, 1)];
    for (final cell in cleared) {
      for (final (dr, dc) in deltas) {
        final r = cell.row + dr;
        final c = cell.col + dc;
        if (!g.inBounds(r, c)) continue;
        if (g.at(r, c).hasObstacle) {
          hits[(row: r, col: c)] = (hits[(row: r, col: c)] ?? 0) + 1;
        }
      }
    }
    return hits;
  }

  void _applyObstacleHits(Grid g, Map<({int row, int col}), int> hits,
      Set<({int row, int col})> clearedOut) {
    hits.forEach((cell, _) {
      final t = g.at(cell.row, cell.col);
      if (!t.hasObstacle) return;
      t.obstacleHealth -= 1;
      _recordObstacleHit(t.obstacle);
      if (t.obstacleHealth <= 0) {
        t.obstacle = ObstacleType.none;
        // Reveal an empty cell so gravity can refill it.
        if (t.color == TileColor.none) clearedOut.add(cell);
      }
    });
  }

  void _recordClear(Tile t) {
    for (final obj in objectives) {
      if (obj.kind == ObjectiveKind.collectColor && obj.color == t.color) {
        obj.add(1);
      }
    }
  }

  void _recordObstacleHit(ObstacleType type) {
    for (final obj in objectives) {
      if (obj.kind == ObjectiveKind.clearObstacle && obj.obstacle == type) {
        obj.add(1);
      }
    }
  }

  SpecialType _outcomeToType(SpecialOutcome o) => switch (o) {
        SpecialOutcome.rocketH => SpecialType.rocketH,
        SpecialOutcome.rocketV => SpecialType.rocketV,
        SpecialOutcome.tnt => SpecialType.tnt,
        SpecialOutcome.lightBall => SpecialType.lightBall,
        SpecialOutcome.propeller => SpecialType.propeller,
        SpecialOutcome.none => SpecialType.none,
      };

  /// Whether at least one legal move exists. If false the board is dead and
  /// should be shuffled.
  bool hasLegalMove() {
    for (var r = 0; r < grid.height; r++) {
      for (var c = 0; c < grid.width; c++) {
        if (grid.at(r, c).isSpecial) return true; // a special is always usable
        // Try swapping right and down.
        for (final (dr, dc) in const [(0, 1), (1, 0)]) {
          final nr = r + dr;
          final nc = c + dc;
          if (!grid.inBounds(nr, nc)) continue;
          if (grid.isBlocked(r, c) || grid.isBlocked(nr, nc)) continue;
          grid.swap(r, c, nr, nc);
          final has = MatchFinder.findMatches(grid).isNotEmpty;
          grid.swap(r, c, nr, nc); // swap back
          if (has) return true;
        }
      }
    }
    return false;
  }

  /// Reshuffles the playable tiles until at least one legal move exists,
  /// preserving obstacles and blocked holes.
  void shuffle() {
    for (var attempt = 0; attempt < 64; attempt++) {
      final movable = <({int row, int col})>[];
      final colors = <TileColor>[];
      for (var r = 0; r < grid.height; r++) {
        for (var c = 0; c < grid.width; c++) {
          final t = grid.at(r, c);
          if (t.isMatchable && !t.isSpecial && !t.hasObstacle) {
            movable.add((row: r, col: c));
            colors.add(t.color);
          }
        }
      }
      colors.shuffle(rng);
      for (var i = 0; i < movable.length; i++) {
        grid.at(movable[i].row, movable[i].col).color = colors[i];
      }
      if (MatchFinder.findMatches(grid).isEmpty && hasLegalMove()) return;
    }
  }
}
