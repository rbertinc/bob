import 'dart:math';

import '../models/grid.dart';
import '../models/tile.dart';

/// Collapse + refill. Tiles fall straight down into empty (non-blocked) cells;
/// fresh random tiles spawn at the top to fill the remainder.
class Gravity {
  /// Pulls every tile down its column past empty cells, then fills the empties
  /// above with new random tiles. Blocked holes are obstacles to flow: tiles
  /// stack on top of them rather than passing through.
  static void applyAndRefill(Grid g, {Random? rng}) {
    final r = rng ?? Random();
    for (var col = 0; col < g.width; col++) {
      _collapseColumn(g, col);
      _refillColumn(g, col, r);
    }
  }

  /// Falls existing tiles down within a column. Blocked holes and obstacles act
  /// as static floors that segment the column — tiles never pass through them.
  static void _collapseColumn(Grid g, int col) {
    var writeRow = g.height - 1;
    for (var row = g.height - 1; row >= 0; row--) {
      if (g.isBlocked(row, col) || g.at(row, col).hasObstacle) {
        // Static floor: everything above it is a separate segment. Reset the
        // write head to just above this floor.
        writeRow = row - 1;
        continue;
      }
      final tile = g.at(row, col);
      if (!tile.isEmpty) {
        if (writeRow != row) {
          g.set(writeRow, col, tile);
          g.set(row, col, Tile.empty());
        }
        writeRow--;
      }
    }
  }

  /// Spawns new tiles into the empty cells of a column (top-down), skipping
  /// blocked floors.
  static void _refillColumn(Grid g, int col, Random r) {
    for (var row = 0; row < g.height; row++) {
      if (g.isBlocked(row, col)) continue;
      if (g.at(row, col).isEmpty && !g.at(row, col).hasObstacle) {
        g.set(row, col, Tile.color(_pickColor(g, row, col, r)));
      }
    }
  }

  /// Picks a color that does not instantly complete a 3-run, re-rolling a few
  /// times to avoid free/unfair cascades on refill.
  static TileColor _pickColor(Grid g, int row, int col, Random r) {
    for (var attempt = 0; attempt < 8; attempt++) {
      final c = kPlayableColors[r.nextInt(kPlayableColors.length)];
      if (!_completesRun(g, row, col, c)) return c;
    }
    return kPlayableColors[r.nextInt(kPlayableColors.length)];
  }

  static bool _completesRun(Grid g, int row, int col, TileColor c) {
    // Two same to the left
    if (col >= 2 && g.at(row, col - 1).color == c && g.at(row, col - 2).color == c) {
      return true;
    }
    // Two same above
    if (row >= 2 && g.at(row - 1, col).color == c && g.at(row - 2, col).color == c) {
      return true;
    }
    return false;
  }
}
