import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/game_config.dart';

/// Lives (hearts) with wall-clock regeneration. Current lives are *computed*
/// from the last-regen timestamp on read, so the count stays correct across app
/// restarts without a running timer.
class LivesState {
  final int lives;
  final DateTime lastRegen;

  const LivesState({required this.lives, required this.lastRegen});

  /// Resolves how many lives are actually available now, given elapsed time.
  LivesState normalized(DateTime now) {
    if (lives >= GameConfig.maxLives) {
      return LivesState(lives: GameConfig.maxLives, lastRegen: now);
    }
    final elapsed = now.difference(lastRegen);
    final regenerated = elapsed.inMilliseconds ~/ GameConfig.lifeRegen.inMilliseconds;
    if (regenerated <= 0) return this;
    final newLives = (lives + regenerated).clamp(0, GameConfig.maxLives);
    final consumed = newLives - lives;
    final newAnchor = newLives >= GameConfig.maxLives
        ? now
        : lastRegen.add(GameConfig.lifeRegen * consumed);
    return LivesState(lives: newLives, lastRegen: newAnchor);
  }

  /// Time until the next life regenerates, or zero when full.
  Duration timeToNext(DateTime now) {
    if (lives >= GameConfig.maxLives) return Duration.zero;
    final next = lastRegen.add(GameConfig.lifeRegen);
    final remaining = next.difference(now);
    return remaining.isNegative ? Duration.zero : remaining;
  }

  LivesState copyWith({int? lives, DateTime? lastRegen}) =>
      LivesState(lives: lives ?? this.lives, lastRegen: lastRegen ?? this.lastRegen);
}

class LivesNotifier extends StateNotifier<LivesState> {
  LivesNotifier()
      : super(LivesState(lives: GameConfig.maxLives, lastRegen: DateTime.now()));

  void _refresh() => state = state.normalized(DateTime.now());

  int get current {
    _refresh();
    return state.lives;
  }

  bool get hasLife => current > 0;

  /// Spends a life on a loss. When at full, starts the regen clock now.
  void consume() {
    _refresh();
    if (state.lives <= 0) return;
    final wasFull = state.lives >= GameConfig.maxLives;
    state = state.copyWith(
      lives: state.lives - 1,
      lastRegen: wasFull ? DateTime.now() : state.lastRegen,
    );
  }

  void grant(int amount) {
    _refresh();
    state = state.copyWith(
      lives: (state.lives + amount).clamp(0, GameConfig.maxLives),
    );
  }
}

final livesProvider =
    StateNotifierProvider<LivesNotifier, LivesState>((ref) => LivesNotifier());
