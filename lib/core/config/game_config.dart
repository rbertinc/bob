/// ALL balance numbers live here. Keep tunables out of logic so they can be
/// iterated on (and later driven by Remote Config) without touching the engine.
class GameConfig {
  const GameConfig._();

  // --- Board ---
  static const int defaultWidth = 7;
  static const int defaultHeight = 8;

  // --- Scoring ---
  /// Base points per cleared tile.
  static const int scorePerTile = 60;

  /// Each successive cascade step in a single move multiplies the score.
  static const int comboBonusPerStep = 20;

  // --- Specials ---
  static const int rocketLength = -1; // -1 == full row/column
  static const int tntRadius = 2;
  static const int tntComboRadius = 4;

  /// Hard cap on cascade/combo recursion depth so a pathological board can
  /// never infinite-loop. The resolver must always converge to IDLE.
  static const int maxCascadeDepth = 64;

  // --- Lives / energy ---
  static const int maxLives = 5;
  static const Duration lifeRegen = Duration(minutes: 30);

  // --- Economy ---
  static const int coinsPerLevelWin = 50;
  static const int continueMovesGranted = 5;

  /// Escalating cost of buying +5 moves on failure (index = times used).
  static const List<int> continueCosts = [900, 1400, 2100, 3200];

  // --- Obstacle hit points ---
  static const int boxHealth = 1;
  static const int cupboardHealth = 8;
  static const int royalEggHealth = 1;

  static int continueCost(int timesUsed) {
    if (timesUsed < continueCosts.length) return continueCosts[timesUsed];
    return continueCosts.last;
  }
}
