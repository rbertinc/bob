import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Player progress through the level map: which level is next and stars earned
/// per level. Total stars feed the castle renovation meta.
class ProgressState {
  /// Highest level unlocked (1-based). The player can replay any level <= this.
  final int unlockedLevel;

  /// stars earned per level id (1..3).
  final Map<int, int> starsByLevel;

  const ProgressState({this.unlockedLevel = 1, this.starsByLevel = const {}});

  int get totalStars =>
      starsByLevel.values.fold(0, (sum, stars) => sum + stars);

  ProgressState copyWith({int? unlockedLevel, Map<int, int>? starsByLevel}) =>
      ProgressState(
        unlockedLevel: unlockedLevel ?? this.unlockedLevel,
        starsByLevel: starsByLevel ?? this.starsByLevel,
      );
}

class ProgressNotifier extends StateNotifier<ProgressState> {
  ProgressNotifier() : super(const ProgressState());

  /// Records a level win: keeps the best star count and unlocks the next level.
  void recordWin(int levelId, int stars) {
    final best = {...state.starsByLevel};
    final prior = best[levelId] ?? 0;
    if (stars > prior) best[levelId] = stars;
    state = state.copyWith(
      starsByLevel: best,
      unlockedLevel: levelId >= state.unlockedLevel ? levelId + 1 : state.unlockedLevel,
    );
  }
}

final progressProvider =
    StateNotifierProvider<ProgressNotifier, ProgressState>(
        (ref) => ProgressNotifier());
