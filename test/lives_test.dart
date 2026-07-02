import 'package:flutter_test/flutter_test.dart';
import 'package:royal_match_clone/app/state/lives_provider.dart';

void main() {
  group('LivesState regeneration', () {
    test('regenerates one life per 30 minutes elapsed', () {
      final now = DateTime(2026, 1, 1, 12, 0);
      final state = LivesState(lives: 2, lastRegen: now.subtract(const Duration(minutes: 65)));
      final result = state.normalized(now);
      expect(result.lives, 4); // 2 + floor(65/30)
    });

    test('caps at the maximum and clears the regen clock when full', () {
      final now = DateTime(2026, 1, 1, 12, 0);
      final state = LivesState(lives: 4, lastRegen: now.subtract(const Duration(hours: 10)));
      final result = state.normalized(now);
      expect(result.lives, 5);
      expect(result.timeToNext(now), Duration.zero);
    });

    test('reports time until the next life', () {
      final now = DateTime(2026, 1, 1, 12, 0);
      final state = LivesState(lives: 1, lastRegen: now.subtract(const Duration(minutes: 5)));
      expect(state.timeToNext(now), const Duration(minutes: 25));
    });
  });
}
