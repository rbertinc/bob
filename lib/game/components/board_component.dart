import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart' show VoidCallback, Curves;

import '../../core/engine/game_session.dart';
import 'tile_component.dart';

/// Renders the board and handles tap-to-select / tap-adjacent-to-swap input.
///
/// Input is never gated on animation: [GameSession.swap] advances the logical
/// state immediately and we re-sync visuals, so the player can keep tapping
/// while pieces are still settling.
class BoardComponent extends PositionComponent with TapCallbacks {
  final GameSession session;
  final VoidCallback onChanged;

  late double _tileSize;
  final List<List<TileComponent?>> _tiles = [];
  ({int row, int col})? _selected;

  BoardComponent({required this.session, required this.onChanged});

  int get _h => session.grid.height;
  int get _w => session.grid.width;

  @override
  Future<void> onLoad() async {
    _layout();
    _buildTiles();
  }

  @override
  void onGameResize(Vector2 newSize) {
    super.onGameResize(newSize);
    if (isMounted) {
      _layout();
      _syncPositions();
    }
  }

  void _layout() {
    final available = findGame()!.size;
    _tileSize = (available.x / _w).clamp(8, available.y / _h);
    size = Vector2(_tileSize * _w, _tileSize * _h);
    position = Vector2((available.x - size.x) / 2, (available.y - size.y) / 2);
  }

  void _buildTiles() {
    for (final row in _tiles) {
      for (final t in row) {
        t?.removeFromParent();
      }
    }
    _tiles.clear();
    for (var r = 0; r < _h; r++) {
      final row = <TileComponent?>[];
      for (var c = 0; c < _w; c++) {
        final comp = TileComponent(
          session.grid.at(r, c),
          size: Vector2.all(_tileSize),
          position: _cellPosition(r, c),
        );
        add(comp);
        row.add(comp);
      }
      _tiles.add(row);
    }
  }

  Vector2 _cellPosition(int r, int c) => Vector2(c * _tileSize, r * _tileSize);

  void _syncPositions() {
    for (var r = 0; r < _h; r++) {
      for (var c = 0; c < _w; c++) {
        _tiles[r][c]
          ?..size = Vector2.all(_tileSize)
          ..position = _cellPosition(r, c);
      }
    }
  }

  /// Rebuilds tile visuals from the (already-settled) grid, with a small pop so
  /// changes read clearly. Cheap and robust for the MVP.
  void _resync() {
    for (var r = 0; r < _h; r++) {
      for (var c = 0; c < _w; c++) {
        final comp = _tiles[r][c]!;
        final before = comp.tile;
        comp.tile = session.grid.at(r, c);
        if (!identical(before, comp.tile)) {
          comp.scale = Vector2.all(0.6);
          comp.add(ScaleEffect.to(
            Vector2.all(1.0),
            EffectController(duration: 0.12, curve: Curves.easeOut),
          ));
        }
      }
    }
  }

  @override
  void onTapDown(TapDownEvent event) {
    final local = event.localPosition;
    final c = (local.x / _tileSize).floor();
    final r = (local.y / _tileSize).floor();
    if (r < 0 || r >= _h || c < 0 || c >= _w) return;
    if (session.grid.isBlocked(r, c)) return;

    final tapped = (row: r, col: c);
    final prev = _selected;

    if (prev == null) {
      _select(tapped);
      return;
    }
    if (prev == tapped) {
      _deselect();
      return;
    }

    // Adjacent -> attempt swap; otherwise move selection.
    final dr = (prev.row - r).abs();
    final dc = (prev.col - c).abs();
    if (dr + dc == 1) {
      _deselect();
      final result = session.swap(prev.row, prev.col, r, c);
      if (result.valid) {
        _resync();
      }
      onChanged();
    } else {
      _deselect();
      _select(tapped);
    }
  }

  void _select(({int row, int col}) cell) {
    _selected = cell;
    _tiles[cell.row][cell.col]!.selected = true;
  }

  void _deselect() {
    final s = _selected;
    if (s != null) _tiles[s.row][s.col]?.selected = false;
    _selected = null;
  }
}
