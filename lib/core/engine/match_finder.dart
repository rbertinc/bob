import '../models/grid.dart';
import '../models/tile.dart';

/// A matched primitive: either a line run (>=3) or a 2x2 square. Primitives that
/// share a cell get merged into one [MatchGroup].
class _Primitive {
  final List<({int row, int col})> cells;
  final bool isRun;
  final bool horizontal; // meaningful only when isRun
  _Primitive(this.cells, {required this.isRun, this.horizontal = false});
  int get length => cells.length;
}

/// The special piece a matched shape should create.
enum SpecialOutcome { none, rocketH, rocketV, tnt, lightBall, propeller }

/// A merged set of matched cells with the special (if any) it produces.
class MatchGroup {
  /// All cells removed by this group.
  final Set<({int row, int col})> cells;

  /// The special to create, or [SpecialOutcome.none].
  final SpecialOutcome outcome;

  /// Where the created special should spawn (the player's moved cell when known,
  /// otherwise a representative cell of the group).
  final ({int row, int col})? spawnAt;

  /// The color of the matched tiles.
  final TileColor color;

  MatchGroup({
    required this.cells,
    required this.outcome,
    required this.color,
    this.spawnAt,
  });
}

/// Detects all matches on a [Grid] and classifies each shape into the special it
/// should create. The [preferredSpawn] cell (the tile the player moved) becomes
/// the spawn point when it belongs to a group, so power-up creation is
/// controllable.
class MatchFinder {
  /// Finds all matches and merges overlapping line-runs and 2x2 squares into
  /// [MatchGroup]s.
  static List<MatchGroup> findMatches(Grid g, {({int row, int col})? preferredSpawn}) {
    final primitives = <_Primitive>[..._findRuns(g), ..._findSquares(g)];
    if (primitives.isEmpty) return const [];

    // Map each cell to the primitives that cover it, for union-find merging.
    final cellToPrims = <({int row, int col}), List<_Primitive>>{};
    for (final p in primitives) {
      for (final cell in p.cells) {
        (cellToPrims[cell] ??= []).add(p);
      }
    }

    final visited = <_Primitive>{};
    final groups = <MatchGroup>[];

    for (final seed in primitives) {
      if (visited.contains(seed)) continue;

      final cluster = <_Primitive>[];
      final stack = [seed];
      while (stack.isNotEmpty) {
        final p = stack.removeLast();
        if (!visited.add(p)) continue;
        cluster.add(p);
        for (final cell in p.cells) {
          for (final other in cellToPrims[cell]!) {
            if (!visited.contains(other)) stack.add(other);
          }
        }
      }

      final cells = <({int row, int col})>{};
      var maxRun = 0;
      var hasH = false;
      var hasV = false;
      var hasSquare = false;
      var longestIsHorizontal = true;
      for (final p in cluster) {
        cells.addAll(p.cells);
        if (p.isRun) {
          if (p.length > maxRun) {
            maxRun = p.length;
            longestIsHorizontal = p.horizontal;
          }
          if (p.horizontal) hasH = true; else hasV = true;
        } else {
          hasSquare = true;
        }
      }

      final color = g.at(seed.cells.first.row, seed.cells.first.col).color;
      final outcome = _classify(
        maxRun: maxRun,
        intersecting: hasH && hasV,
        square: hasSquare,
        longestIsHorizontal: longestIsHorizontal,
      );

      final spawn = (preferredSpawn != null && cells.contains(preferredSpawn))
          ? preferredSpawn
          : cells.first;

      groups.add(MatchGroup(cells: cells, outcome: outcome, color: color, spawnAt: spawn));
    }

    return groups;
  }

  /// All horizontal/vertical runs of length >= 3.
  static List<_Primitive> _findRuns(Grid g) {
    final runs = <_Primitive>[];

    for (var r = 0; r < g.height; r++) {
      var start = 0;
      for (var c = 1; c <= g.width; c++) {
        final ended = c == g.width ||
            !_sameColor(g, r, c, r, start) ||
            !g.at(r, start).isMatchable;
        if (ended) {
          if (c - start >= 3 && g.at(r, start).isMatchable) {
            runs.add(_Primitive(
              [for (var cc = start; cc < c; cc++) (row: r, col: cc)],
              isRun: true,
              horizontal: true,
            ));
          }
          start = c;
        }
      }
    }

    for (var c = 0; c < g.width; c++) {
      var start = 0;
      for (var r = 1; r <= g.height; r++) {
        final ended = r == g.height ||
            !_sameColor(g, r, c, start, c) ||
            !g.at(start, c).isMatchable;
        if (ended) {
          if (r - start >= 3 && g.at(start, c).isMatchable) {
            runs.add(_Primitive(
              [for (var rr = start; rr < r; rr++) (row: rr, col: c)],
              isRun: true,
              horizontal: false,
            ));
          }
          start = r;
        }
      }
    }

    return runs;
  }

  /// All 2x2 blocks of one color. A square is a valid match on its own (Royal
  /// Match rule) and is the only shape that creates a Propeller.
  static List<_Primitive> _findSquares(Grid g) {
    final squares = <_Primitive>[];
    for (var r = 0; r < g.height - 1; r++) {
      for (var c = 0; c < g.width - 1; c++) {
        final a = g.at(r, c);
        if (!a.isMatchable) continue;
        if (_sameColor(g, r, c, r, c + 1) &&
            _sameColor(g, r, c, r + 1, c) &&
            _sameColor(g, r, c, r + 1, c + 1)) {
          squares.add(_Primitive([
            (row: r, col: c),
            (row: r, col: c + 1),
            (row: r + 1, col: c),
            (row: r + 1, col: c + 1),
          ], isRun: false));
        }
      }
    }
    return squares;
  }

  static bool _sameColor(Grid g, int r1, int c1, int r2, int c2) {
    final a = g.at(r1, c1);
    final b = g.at(r2, c2);
    return a.isMatchable && b.isMatchable && a.color == b.color;
  }

  /// Shape -> special. Check order encodes the power hierarchy:
  /// Light Ball (5) > TNT (L/T) > Rocket (4) > Propeller (2x2).
  static SpecialOutcome _classify({
    required int maxRun,
    required bool intersecting,
    required bool square,
    required bool longestIsHorizontal,
  }) {
    if (maxRun >= 5) return SpecialOutcome.lightBall;
    if (intersecting) return SpecialOutcome.tnt;
    if (maxRun == 4) {
      return longestIsHorizontal ? SpecialOutcome.rocketH : SpecialOutcome.rocketV;
    }
    if (square) return SpecialOutcome.propeller;
    return SpecialOutcome.none; // plain 3
  }
}
