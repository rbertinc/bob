/// Pure-Dart tile model. No Flutter / Flame imports — keep it that way so the
/// whole match-3 simulation stays unit-testable and engine-agnostic.

/// Royal Match uses exactly 4 tile colors (Crown, Book, Shield, Leaf). Fewer
/// colors = more frequent matches = a faster, more forgiving feel. [none] is a
/// sentinel for empty / cleared cells.
enum TileColor { crown, book, shield, leaf, none }

/// The four playable colors, in a stable order. Useful for random spawning and
/// for "most common color" scans (Light Ball).
const List<TileColor> kPlayableColors = [
  TileColor.crown,
  TileColor.book,
  TileColor.shield,
  TileColor.leaf,
];

/// Special-piece type carried by a tile.
///
/// A special's *direction* (for rockets) is decided at creation time from the
/// match that made it — never randomly — so power-up creation feels intentional.
enum SpecialType {
  none,
  rocketH, // clears its row
  rocketV, // clears its column
  tnt, // clears a 2-tile radius
  lightBall, // removes every tile of the most common color on the board
  propeller, // flies to an objective-relevant target, clears it + neighbours
}

/// Obstacle layer sitting on/under a tile. Modeled as a separate field (not a
/// color) so match logic ignores it but the CLEARING step can damage it.
enum ObstacleType { none, box, grass, cupboard, mailbox, royalEgg, potionBottle }

/// A single board cell.
///
/// A "hole" / permanently blocked cell is represented by [blocked] == true; its
/// color is always [TileColor.none] and tiles never fall into it.
class Tile {
  TileColor color;
  SpecialType special;
  ObstacleType obstacle;

  /// Remaining hits for a layered obstacle (e.g. a double-layer box == 2).
  int obstacleHealth;

  /// Permanently blocked cell (a board "hole"). Distinct from an empty cell,
  /// which is just [color] == none.
  final bool blocked;

  Tile({
    this.color = TileColor.none,
    this.special = SpecialType.none,
    this.obstacle = ObstacleType.none,
    this.obstacleHealth = 0,
    this.blocked = false,
  });

  /// An empty (cleared) but fillable cell.
  factory Tile.empty() => Tile();

  /// A permanently blocked hole.
  factory Tile.blocked() => Tile(blocked: true);

  /// A plain colored tile.
  factory Tile.color(TileColor c) => Tile(color: c);

  bool get isEmpty => color == TileColor.none && special == SpecialType.none;
  bool get isSpecial => special != SpecialType.none;
  bool get hasObstacle => obstacle != ObstacleType.none;

  /// Whether this tile can participate in color matching. Blocked holes and
  /// obstacles that lock the tile beneath them are excluded by the caller; here
  /// we only require a real playable color.
  bool get isMatchable => !blocked && color != TileColor.none;

  Tile copy() => Tile(
        color: color,
        special: special,
        obstacle: obstacle,
        obstacleHealth: obstacleHealth,
        blocked: blocked,
      );

  @override
  String toString() {
    if (blocked) return 'X';
    if (special != SpecialType.none) return special.name;
    if (color == TileColor.none) return '.';
    return color.name[0]; // c/b/s/l
  }
}
