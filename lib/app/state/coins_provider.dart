import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Soft currency. Sources: winning levels, daily bonus, chests. Sinks:
/// continue (+5 moves), boosters, lives. Keep the ledger readable so balance
/// can be tuned in one place.
class CoinsNotifier extends StateNotifier<int> {
  CoinsNotifier([int initial = 500]) : super(initial);

  void earn(int amount) => state = state + amount;

  /// Attempts to spend [amount]; returns false (no change) if too poor.
  bool spend(int amount) {
    if (state < amount) return false;
    state = state - amount;
    return true;
  }
}

final coinsProvider =
    StateNotifierProvider<CoinsNotifier, int>((ref) => CoinsNotifier());
