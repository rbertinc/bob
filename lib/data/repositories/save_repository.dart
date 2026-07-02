import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Local-first persistence for meta state (lives, coins, progress, castle). A
/// single-player match-3 needs no server to be playable; add cloud save later.
class SaveRepository {
  static const _key = 'royal_match_save_v1';

  Future<Map<String, dynamic>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return {};
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return {};
    }
  }

  Future<void> save(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(data));
  }
}
