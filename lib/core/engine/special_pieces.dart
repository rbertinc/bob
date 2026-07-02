import '../config/game_config.dart';
import '../models/grid.dart';
import '../models/tile.dart';

/// Computes the set of cells a single special piece clears when activated.
/// Returns positions only; the resolver applies the removal and chains any
/// specials caught in the blast.
class SpecialPieces {
  /// Cells affected by activating the special at (row, col).
  static Set<({int row, int col})> activation(Grid g, int row, int col) {
    final special = g.at(row, col).special;
    switch (special) {
      case SpecialType.rocketH:
        return _row(g, row);
      case SpecialType.rocketV:
        return _column(g, col);
      case SpecialType.tnt:
        return _radius(g, row, col, GameConfig.tntRadius);
      case SpecialType.lightBall:
        return _mostCommonColor(g);
      case SpecialType.propeller:
        return _propellerTarget(g, row, col);
      case SpecialType.none:
        return {(row: row, col: col)};
    }
  }

  static Set<({int row, int col})> _row(Grid g, int row) => {
        for (var c = 0; c < g.width; c++)
          if (!g.isBlocked(row, c)) (row: row, col: c),
      };

  static Set<({int row, int col})> _column(Grid g, int col) => {
        for (var r = 0; r < g.height; r++)
          if (!g.isBlocked(r, col)) (row: r, col: col),
      };

  static Set<({int row, int col})> _radius(Grid g, int row, int col, int radius) {
    final cells = <({int row, int col})>{};
    for (var r = row - radius; r <= row + radius; r++) {
      for (var c = col - radius; c <= col + radius; c++) {
        if (g.inBounds(r, c) && !g.isBlocked(r, c)) cells.add((row: r, col: c));
      }
    }
    return cells;
  }

  /// Light Ball: every tile of the most common playable color on the board.
  static Set<({int row, int col})> _mostCommonColor(Grid g) {
    final counts = <TileColor, int>{};
    for (var r = 0; r < g.height; r++) {
      for (var c = 0; c < g.width; c++) {
        final t = g.at(r, c);
        if (t.isMatchable) counts[t.color] = (counts[t.color] ?? 0) + 1;
      }
    }
    if (counts.isEmpty) return {};
    final target =
        counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
    return {
      for (var r = 0; r < g.height; r++)
        for (var c = 0; c < g.width; c++)
          if (g.at(r, c).color == target) (row: r, col: c),
    };
  }

  /// Propeller: in the MVP it targets the highest remaining obstacle, else the
  /// top-left-most tile, clearing it plus orthogonal neighbours. The resolver
  /// can override the target using live objective priority.
  static Set<({int row, int col})> _propellerTarget(Grid g, int row, int col) {
    ({int row, int col})? target;
    for (var r = 0; r < g.height && target == null; r++) {
      for (var c = 0; c < g.width; c++) {
        if (g.at(r, c).hasObstacle) {
          target = (row: r, col: c);
          break;
        }
      }
    }
    target ??= (row: row, col: col);
    final cells = <({int row, int col})>{target};
    const deltas = [(-1, 0), (1, 0), (0, -1), (0, 1)];
    for (final (dr, dc) in deltas) {
      final r = target.row + dr;
      final c = target.col + dc;
      if (g.inBounds(r, c) && !g.isBlocked(r, c)) cells.add((row: r, col: c));
    }
    return cells;
  }
}
