import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config/game_config.dart';
import '../../core/engine/game_session.dart';
import '../../core/models/level.dart';
import '../../core/models/level_objective.dart';
import '../../game/match3_game.dart';
import '../../data/repositories/level_repository.dart';
import '../state/coins_provider.dart';
import '../state/lives_provider.dart';
import '../state/progress_provider.dart';
import 'win_lose_dialogs.dart';

/// Hosts the Flame board for one level plus the HUD (moves, score, objectives)
/// and win/lose flow.
class LevelScreen extends ConsumerStatefulWidget {
  final int levelId;
  const LevelScreen({super.key, required this.levelId});

  @override
  ConsumerState<LevelScreen> createState() => _LevelScreenState();
}

class _LevelScreenState extends ConsumerState<LevelScreen> {
  final _repo = const LevelRepository();
  Level? _level;
  GameSession? _session;
  Match3Game? _game;
  int _continuesUsed = 0;
  bool _dialogOpen = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final level = await _repo.load(widget.levelId);
    setState(() {
      _level = level;
      _startSession(level);
    });
  }

  void _startSession(Level level) {
    _continuesUsed = 0;
    final session = GameSession.start(level);
    _session = session;
    _game = Match3Game(session: session, onChanged: _onBoardChanged);
  }

  void _onBoardChanged() {
    if (!mounted) return;
    setState(() {});
    final session = _session!;
    if (session.status == SessionStatus.won && !_dialogOpen) {
      _showWin();
    } else if (session.status == SessionStatus.lost && !_dialogOpen) {
      _showLose();
    }
  }

  void _showWin() {
    _dialogOpen = true;
    final session = _session!;
    final stars = session.stars;
    final coins = GameConfig.coinsPerLevelWin;
    ref.read(coinsProvider.notifier).earn(coins);
    ref.read(progressProvider.notifier).recordWin(widget.levelId, stars);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => WinDialog(
        stars: stars,
        score: session.score,
        coinsEarned: coins,
        onContinue: () {
          Navigator.of(context).pop();
          context.go('/');
        },
      ),
    );
  }

  void _showLose() {
    _dialogOpen = true;
    final cost = GameConfig.continueCost(_continuesUsed);
    final coins = ref.read(coinsProvider);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => LoseDialog(
        continueCost: cost,
        canAfford: coins >= cost,
        onBuyMoves: () {
          if (ref.read(coinsProvider.notifier).spend(cost)) {
            _continuesUsed++;
            _session!.grantMoves(GameConfig.continueMovesGranted);
            _dialogOpen = false;
            Navigator.of(context).pop();
            setState(() {});
          }
        },
        onRetry: () {
          ref.read(livesProvider.notifier).consume();
          _dialogOpen = false;
          Navigator.of(context).pop();
          setState(() => _startSession(_level!));
        },
        onQuit: () {
          ref.read(livesProvider.notifier).consume();
          Navigator.of(context).pop();
          context.go('/');
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final level = _level;
    final session = _session;
    if (level == null || session == null || _game == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _Hud(session: session, onClose: () => context.go('/')),
            Expanded(child: GameWidget(game: _game!)),
            _ObjectiveBar(objectives: session.objectives),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

class _Hud extends StatelessWidget {
  final GameSession session;
  final VoidCallback onClose;
  const _Hud({required this.session, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          IconButton(onPressed: onClose, icon: const Icon(Icons.close)),
          const Spacer(),
          Column(
            children: [
              const Text('Moves', style: TextStyle(fontSize: 12)),
              Text('${session.movesLeft}',
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            ],
          ),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text('Score', style: TextStyle(fontSize: 12)),
              Text('${session.score}',
                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ObjectiveBar extends StatelessWidget {
  final List<LevelObjective> objectives;
  const _ObjectiveBar({required this.objectives});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (final obj in objectives)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: obj.isComplete ? Colors.green.shade700 : Colors.black26,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    obj.isComplete ? Icons.check : _iconFor(obj),
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Text('${obj.remaining}',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  IconData _iconFor(LevelObjective obj) {
    switch (obj.kind) {
      case ObjectiveKind.clearObstacle:
        return Icons.inventory_2;
      case ObjectiveKind.reachScore:
        return Icons.emoji_events;
      default:
        return Icons.diamond;
    }
  }
}
