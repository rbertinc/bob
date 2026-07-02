import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../state/coins_provider.dart';
import '../state/lives_provider.dart';
import '../state/progress_provider.dart';

/// Vertical level map. Shows lives/coins/stars and a scrolling path of nodes;
/// nodes above the unlocked level are locked.
class MapScreen extends ConsumerWidget {
  const MapScreen({super.key});

  static const int _totalLevels = 20;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final coins = ref.watch(coinsProvider);
    final lives = ref.watch(livesProvider).lives;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _TopBar(lives: lives, coins: coins, stars: progress.totalStars),
            Expanded(
              child: ListView.builder(
                reverse: true,
                padding: const EdgeInsets.symmetric(vertical: 24),
                itemCount: _totalLevels,
                itemBuilder: (context, index) {
                  final levelId = index + 1;
                  final unlocked = levelId <= progress.unlockedLevel;
                  final stars = progress.starsByLevel[levelId] ?? 0;
                  return _LevelNode(
                    levelId: levelId,
                    unlocked: unlocked,
                    stars: stars,
                    alignLeft: index.isEven,
                    onTap: unlocked ? () => context.push('/level/$levelId') : null,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final int lives;
  final int coins;
  final int stars;
  const _TopBar({required this.lives, required this.coins, required this.stars});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _Chip(icon: Icons.favorite, color: Colors.redAccent, value: '$lives'),
          _Chip(icon: Icons.star, color: Colors.amber, value: '$stars'),
          _Chip(icon: Icons.monetization_on, color: Colors.amber, value: '$coins'),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String value;
  const _Chip({required this.icon, required this.color, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.black26,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 6),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _LevelNode extends StatelessWidget {
  final int levelId;
  final bool unlocked;
  final int stars;
  final bool alignLeft;
  final VoidCallback? onTap;

  const _LevelNode({
    required this.levelId,
    required this.unlocked,
    required this.stars,
    required this.alignLeft,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignLeft ? Alignment.centerLeft : Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
        child: GestureDetector(
          onTap: onTap,
          child: Column(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: unlocked ? const Color(0xFFF4B740) : Colors.grey.shade700,
                  border: Border.all(color: Colors.white24, width: 3),
                ),
                alignment: Alignment.center,
                child: unlocked
                    ? Text('$levelId',
                        style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87))
                    : const Icon(Icons.lock, color: Colors.white54),
              ),
              if (stars > 0)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(
                    3,
                    (i) => Icon(Icons.star,
                        size: 16,
                        color: i < stars ? Colors.amber : Colors.white24),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
