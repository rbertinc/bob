import 'dart:math';

import 'tile.dart';

/// A fixed-size 2D board of [Tile]s, addressed as (row, col) with row 0 at the
/// top. Pure data + cheap helpers; all engine algorithms operate on this.
///
/// Always simulate on a [copy] so the renderer can animate the diff between the
/// old and new states.
class Grid {
  final int width;
  final int height;
  final List<List<Tile>> cells;

  Grid(this.width, this.height, this.cells)
      : assert(cells.length == height),
        assert(cells.every((row) => row.length == width));

  /// An all-empty grid of the given size.
  factory Grid.empty(int width, int height) {
    return Grid(
      width,
      height,
      List.generate(height, (_) => List.generate(width, (_) => Tile.empty())),
    );
  }

  /// A grid filled with random playable colors. Optionally seeded for
  /// deterministic tests, and optionally avoiding tiles that already match.
  factory Grid.random(int width, int height, {Random? rng, bool avoidMatches = true}) {
    final r = rng ?? Random();
    final g = Grid.empty(width, height);
    for (var row = 0; row < height; row++) {
      for (var col = 0; col < width; col++) {
        g.set(row, col, Tile.color(_pickColor(g, row, col, r, avoidMatches)));
      }
    }
    return g;
  }

  static TileColor _pickColor(Grid g, int row, int col, Random r, bool avoid) {
    for (var attempt = 0; attempt < 10; attempt++) {
      final c = kPlayableColors[r.nextInt(kPlayableColors.length)];
      if (!avoid || !_wouldMatch(g, row, col, c)) return c;
    }
    return kPlayableColors[r.nextInt(kPlayableColors.length)];
  }

  /// True if placing [c] at (row,col) immediately completes a run of 3 with the
  /// two cells already filled above or to the left.
  static bool _wouldMatch(Grid g, int row, int col, TileColor c) {
    if (col >= 2 &&
        g.at(row, col - 1).color == c &&
        g.at(row, col - 2).color == c) {
      return true;
    }
    if (row >= 2 &&
        g.at(row - 1, col).color == c &&
        g.at(row - 2, col).color == c) {
      return true;
    }
    return false;
  }

  bool inBounds(int row, int col) =>
      row >= 0 && row < height && col >= 0 && col < width;

  Tile at(int row, int col) => cells[row][col];

  void set(int row, int col, Tile t) => cells[row][col] = t;

  /// Moves a tile from (fromR,fromC) to (toR,toC), leaving an empty cell behind.
  void move(int fromR, int fromC, int toR, int toC) {
    cells[toR][toC] = cells[fromR][fromC];
    cells[fromR][fromC] = Tile.empty();
  }

  /// A blocked hole — tiles can never occupy it.
  bool isBlocked(int row, int col) => cells[row][col].blocked;

  /// Two cells are adjacent if they differ by exactly one step orthogonally.
  static bool areAdjacent(int r1, int c1, int r2, int c2) {
    final dr = (r1 - r2).abs();
    final dc = (c1 - c2).abs();
    return (dr + dc) == 1;
  }

  /// Swaps the contents of two cells in place.
  void swap(int r1, int c1, int r2, int c2) {
    final tmp = cells[r1][c1];
    cells[r1][c1] = cells[r2][c2];
    cells[r2][c2] = tmp;
  }

  Grid copy() {
    return Grid(
      width,
      height,
      List.generate(
        height,
        (r) => List.generate(width, (c) => cells[r][c].copy()),
      ),
    );
  }

  @override
  String toString() {
    return cells.map((row) => row.map((t) => t.toString()).join(' ')).join('\n');
  }
}
