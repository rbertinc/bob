import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/material.dart' show Colors;

import '../../core/models/tile.dart';

/// Visual for one cell. The MVP uses colored rounded rectangles + glyphs instead
/// of sprites, so mechanics can be tuned before art is committed. The board
/// state is the source of truth; this component only visualizes a [Tile].
class TileComponent extends PositionComponent {
  Tile tile;
  bool selected = false;

  TileComponent(this.tile, {required Vector2 size, required Vector2 position})
      : super(size: size, position: position);

  static const Map<TileColor, Color> _colors = {
    TileColor.crown: Color(0xFFF4B740), // gold
    TileColor.book: Color(0xFF4C6FFF), // blue
    TileColor.shield: Color(0xFFE5484D), // red
    TileColor.leaf: Color(0xFF30A46C), // green
    TileColor.none: Color(0x00000000),
  };

  @override
  void render(Canvas canvas) {
    if (tile.blocked) return; // holes draw nothing

    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(2, 2, size.x - 4, size.y - 4),
      const Radius.circular(8),
    );

    if (tile.isSpecial) {
      canvas.drawRRect(rect, Paint()..color = const Color(0xFFEEEEEE));
      _drawSpecialGlyph(canvas);
    } else if (tile.color != TileColor.none) {
      canvas.drawRRect(rect, Paint()..color = _colors[tile.color]!);
    }

    if (tile.hasObstacle) {
      _drawObstacle(canvas, rect);
    }

    if (selected) {
      canvas.drawRRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4
          ..color = Colors.white,
      );
    }
  }

  void _drawSpecialGlyph(Canvas canvas) {
    final paint = Paint()..color = const Color(0xFF222222);
    final cx = size.x / 2;
    final cy = size.y / 2;
    switch (tile.special) {
      case SpecialType.rocketH:
        canvas.drawRect(Rect.fromCenter(center: Offset(cx, cy), width: size.x * 0.7, height: 6), paint);
      case SpecialType.rocketV:
        canvas.drawRect(Rect.fromCenter(center: Offset(cx, cy), width: 6, height: size.y * 0.7), paint);
      case SpecialType.tnt:
        canvas.drawCircle(Offset(cx, cy), size.x * 0.28, paint..color = const Color(0xFFD32F2F));
      case SpecialType.lightBall:
        canvas.drawCircle(Offset(cx, cy), size.x * 0.30, paint..color = const Color(0xFF7E57C2));
      case SpecialType.propeller:
        canvas.drawCircle(Offset(cx, cy), size.x * 0.10, paint..color = const Color(0xFF00897B));
      case SpecialType.none:
        break;
    }
  }

  void _drawObstacle(Canvas canvas, RRect rect) {
    canvas.drawRRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = const Color(0xCC6D4C41), // brown crate frame
    );
  }
}
