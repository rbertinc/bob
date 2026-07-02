import '../config/game_config.dart';
import '../models/grid.dart';
import '../models/tile.dart';
import 'special_pieces.dart';

/// Resolves the "wow" interactions when two special pieces are swapped together.
/// Implemented as a lookup keyed on the unordered pair of [SpecialType]s.
class Combos {
  /// Returns the cells cleared by combining the specials at [a] and [b], or
  /// null if this pair has no special combo (caller should activate each one
  /// independently instead).
  static Set<({int row, int col})>? activate(
    Grid g,
    ({int row, int col}) a,
    ({int row, int col}) b,
  ) {
    final sa = g.at(a.row, a.col).special;
    final sb = g.at(b.row, b.col).special;
    if (sa == SpecialType.none || sb == SpecialType.none) return null;

    final pair = {sa, sb};
    final center = b; // the swapped-into cell acts as the combo origin

    bool has(SpecialType x, SpecialType y) =>
        pair.containsAll({x, y}) || (x == y && sa == x && sb == x);

    // Rocket + Rocket -> full row AND column
    if (_bothRockets(sa, sb)) {
      return {...SpecialPieces.activation(g, center.row, center.col), ..._cross(g, center)};
    }
    // Rocket + TNT -> 3 rows and 3 columns centered on the tile
    if (_isRocket(sa) && sb == SpecialType.tnt ||
        _isRocket(sb) && sa == SpecialType.tnt) {
      return _thickCross(g, center, 1);
    }
    // TNT + TNT -> larger radius
    if (has(SpecialType.tnt, SpecialType.tnt)) {
      return _radius(g, center, GameConfig.tntComboRadius);
    }
    // Light Ball + Light Ball -> entire board
    if (has(SpecialType.lightBall, SpecialType.lightBall)) {
      return _wholeBoard(g);
    }
    // Light Ball + (Rocket/TNT/Propeller) -> convert most-common color into that
    // power-up and trigger them. Modeled here as: clear most-common color cells
    // plus a cross/radius blast at center.
    if (pair.contains(SpecialType.lightBall)) {
      final other = sa == SpecialType.lightBall ? sb : sa;
      final cells = SpecialPieces.activation(
        g,
        // temporarily treat center as a light ball
        center.row,
        center.col,
      );
      final blast = other == SpecialType.tnt
          ? _radius(g, center, GameConfig.tntRadius)
          : _cross(g, center);
      return {..._mostCommon(g), ...cells, ...blast};
    }
    // Propeller combos: carry the partner to a target. MVP: union of both
    // activations.
    if (pair.contains(SpecialType.propeller)) {
      return {
        ...SpecialPieces.activation(g, a.row, a.col),
        ...SpecialPieces.activation(g, b.row, b.col),
      };
    }

    // Fallback: union of both individual activations.
    return {
      ...SpecialPieces.activation(g, a.row, a.col),
      ...SpecialPieces.activation(g, b.row, b.col),
    };
  }

  static bool _isRocket(SpecialType s) =>
      s == SpecialType.rocketH || s == SpecialType.rocketV;
  static bool _bothRockets(SpecialType a, SpecialType b) =>
      _isRocket(a) && _isRocket(b);

  static Set<({int row, int col})> _cross(Grid g, ({int row, int col}) c) => {
        for (var col = 0; col < g.width; col++)
          if (!g.isBlocked(c.row, col)) (row: c.row, col: col),
        for (var row = 0; row < g.height; row++)
          if (!g.isBlocked(row, c.col)) (row: row, col: c.col),
      };

  static Set<({int row, int col})> _thickCross(
      Grid g, ({int row, int col}) c, int half) {
    final cells = <({int row, int col})>{};
    for (var dr = -half; dr <= half; dr++) {
      final r = c.row + dr;
      if (r < 0 || r >= g.height) continue;
      for (var col = 0; col < g.width; col++) {
        if (!g.isBlocked(r, col)) cells.add((row: r, col: col));
      }
    }
    for (var dc = -half; dc <= half; dc++) {
      final col = c.col + dc;
      if (col < 0 || col >= g.width) continue;
      for (var row = 0; row < g.height; row++) {
        if (!g.isBlocked(row, col)) cells.add((row: row, col: col));
      }
    }
    return cells;
  }

  static Set<({int row, int col})> _radius(
      Grid g, ({int row, int col}) c, int radius) {
    final cells = <({int row, int col})>{};
    for (var r = c.row - radius; r <= c.row + radius; r++) {
      for (var col = c.col - radius; col <= c.col + radius; col++) {
        if (g.inBounds(r, col) && !g.isBlocked(r, col)) {
          cells.add((row: r, col: col));
        }
      }
    }
    return cells;
  }

  static Set<({int row, int col})> _wholeBoard(Grid g) => {
        for (var r = 0; r < g.height; r++)
          for (var c = 0; c < g.width; c++)
            if (!g.isBlocked(r, c)) (row: r, col: c),
      };

  static Set<({int row, int col})> _mostCommon(Grid g) {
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
}
