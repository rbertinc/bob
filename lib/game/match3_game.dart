import 'package:flame/game.dart';
import 'package:flutter/material.dart' show VoidCallback;

import '../core/engine/game_session.dart';
import 'components/board_component.dart';

/// The Flame game host. Thin: it owns a [GameSession] (pure logic) and a
/// [BoardComponent] (rendering/input). All gameplay decisions live in the core.
class Match3Game extends FlameGame {
  final GameSession session;

  /// Called after any state-changing interaction so the surrounding Flutter UI
  /// (moves left, score, win/lose) can rebuild.
  final VoidCallback onChanged;

  Match3Game({required this.session, required this.onChanged});

  @override
  Color backgroundColor() => const Color(0xFF1B2A4A);

  @override
  Future<void> onLoad() async {
    await add(BoardComponent(session: session, onChanged: onChanged));
  }
}
