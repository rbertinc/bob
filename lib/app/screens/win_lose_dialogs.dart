import 'package:flutter/material.dart';

/// Win celebration: stars earned + coins, continue to map.
class WinDialog extends StatelessWidget {
  final int stars;
  final int score;
  final int coinsEarned;
  final VoidCallback onContinue;

  const WinDialog({
    super.key,
    required this.stars,
    required this.score,
    required this.coinsEarned,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Center(child: Text('Level Complete!')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              3,
              (i) => Icon(Icons.star,
                  size: 44, color: i < stars ? Colors.amber : Colors.white24),
            ),
          ),
          const SizedBox(height: 12),
          Text('Score: $score'),
          Text('Coins +$coinsEarned'),
        ],
      ),
      actions: [
        Center(
          child: FilledButton(onPressed: onContinue, child: const Text('Continue')),
        ),
      ],
    );
  }
}

/// Out-of-moves: offer +5 moves for coins (escalating cost) or retry.
class LoseDialog extends StatelessWidget {
  final int continueCost;
  final bool canAfford;
  final VoidCallback onBuyMoves;
  final VoidCallback onRetry;
  final VoidCallback onQuit;

  const LoseDialog({
    super.key,
    required this.continueCost,
    required this.canAfford,
    required this.onBuyMoves,
    required this.onRetry,
    required this.onQuit,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Center(child: Text('Out of Moves')),
      content: const Text('Add 5 more moves and keep going?',
          textAlign: TextAlign.center),
      actions: [
        FilledButton.icon(
          onPressed: canAfford ? onBuyMoves : null,
          icon: const Icon(Icons.monetization_on, color: Colors.amber),
          label: Text('+5 moves ($continueCost)'),
        ),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
        TextButton(onPressed: onQuit, child: const Text('Quit')),
      ],
    );
  }
}
