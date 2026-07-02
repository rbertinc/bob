import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../../core/models/level.dart';

/// Loads level definitions from bundled JSON assets. Swap this implementation
/// for a Remote Config–backed one later without touching the engine.
class LevelRepository {
  const LevelRepository();

  /// Loads level [id] from assets/levels/level_xxx.json.
  Future<Level> load(int id) async {
    final path = 'assets/levels/level_${id.toString().padLeft(3, '0')}.json';
    final raw = await rootBundle.loadString(path);
    return Level.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  /// Parses a level directly from a JSON map (useful for tests / Remote Config).
  Level parse(Map<String, dynamic> json) => Level.fromJson(json);
}
