import 'package:royal_match_clone/core/models/grid.dart';
import 'package:royal_match_clone/core/models/tile.dart';

/// Builds a grid from a compact text layout for deterministic tests.
///
/// Each row is a string of single-char codes (spaces ignored):
///   c=crown  b=book  s=shield  l=leaf  .=empty  X=blocked
Grid gridFromRows(List<String> rows) {
  final cleaned = rows.map((r) => r.replaceAll(' ', '')).toList();
  final height = cleaned.length;
  final width = cleaned.first.length;
  final cells = List.generate(
    height,
    (r) => List.generate(width, (c) => _tileFromCode(cleaned[r][c])),
  );
  return Grid(width, height, cells);
}

Tile _tileFromCode(String code) {
  switch (code) {
    case 'c':
      return Tile.color(TileColor.crown);
    case 'b':
      return Tile.color(TileColor.book);
    case 's':
      return Tile.color(TileColor.shield);
    case 'l':
      return Tile.color(TileColor.leaf);
    case 'X':
      return Tile.blocked();
    case '.':
    default:
      return Tile.empty();
  }
}

/// Convenience: color of the tile at (r,c).
TileColor colorAt(Grid g, int r, int c) => g.at(r, c).color;
