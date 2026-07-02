import 'dart:math';

import '../models/grid.dart';
import '../models/level.dart';
import '../models/level_objective.dart';
import 'resolver.dart';

enum SessionStatus { playing, won, lost }

/// Drives a single level: holds the live board, remaining moves, score, and
/// objective progress; decides win/lose. Pure Dart — the renderer observes it.
class GameSession {
  final Level level;
  final Grid grid;
  final List<LevelObjective> objectives;
  final Resolver resolver;

  int movesLeft;
  int score = 0;
  SessionStatus status = SessionStatus.playing;

  GameSession._(this.level, this.grid, this.objectives, this.resolver, this.movesLeft);

  factory GameSession.start(Level level, {int? seed}) {
    final grid = level.buildGrid(seed: seed);
    final objectives = level.objectives.map((o) => o.copy()).toList();
    final resolver = Resolver(grid, objectives, rng: seed != null ? Random(seed) : null);
    // Make sure the starting board has a legal move and no pre-made matches.
    if (!resolver.hasLegalMove()) resolver.shuffle();
    return GameSession._(level, grid, objectives, resolver, level.moves);
  }

  /// Builds a session over an explicit, pre-built [grid] (deterministic — used
  /// by tests and by boosters that need a known board). The grid is taken as-is.
  factory GameSession.withGrid(Level level, Grid grid, {Random? rng}) {
    final objectives = level.objectives.map((o) => o.copy()).toList();
    final resolver = Resolver(grid, objectives, rng: rng);
    return GameSession._(level, grid, objectives, resolver, level.moves);
  }

  bool get allObjectivesMet => objectives.every((o) => o.isComplete);

  /// Applies a player swap. A successful (move-consuming) swap decrements the
  /// move counter; an illegal swap does not. Boosters call [resolveCells]
  /// instead so they never consume a move.
  ResolveResult swap(int r1, int c1, int r2, int c2) {
    if (status != SessionStatus.playing) return ResolveResult.invalid;
    final result = resolver.trySwap(r1, c1, r2, c2);
    if (!result.valid) return result;

    score += result.scoreGained;
    movesLeft -= 1;
    _ensureAlive();
    _evaluate();
    return result;
  }

  /// Grants extra moves (the "continue" sink) and resumes play.
  void grantMoves(int amount) {
    if (status == SessionStatus.lost) status = SessionStatus.playing;
    movesLeft += amount;
  }

  /// Stars earned if the level were to end now.
  int get stars => allObjectivesMet ? level.starsForScore(score) : 0;

  void _ensureAlive() {
    if (!resolver.hasLegalMove()) resolver.shuffle();
  }

  void _evaluate() {
    if (allObjectivesMet) {
      status = SessionStatus.won;
    } else if (movesLeft <= 0) {
      status = SessionStatus.lost;
    }
  }
}
