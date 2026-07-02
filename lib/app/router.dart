import 'package:go_router/go_router.dart';

import 'screens/level_screen.dart';
import 'screens/map_screen.dart';

/// App navigation. The board lives inside [LevelScreen] as a Flame GameWidget;
/// everything else is plain Flutter.
final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const MapScreen(),
    ),
    GoRoute(
      path: '/level/:id',
      builder: (context, state) {
        final id = int.tryParse(state.pathParameters['id'] ?? '1') ?? 1;
        return LevelScreen(levelId: id);
      },
    ),
  ],
);
