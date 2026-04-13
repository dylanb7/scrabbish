import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;

class WinBanner extends PositionComponent {
  double time = 0.0;
  double opacity = 0.0;

  WinBanner() : super(position: Vector2(0, -150), anchor: Anchor.center);

  @override
  void update(double dt) {
    super.update(dt);
    time += dt;

    final scaleT = (time / 0.6).clamp(0.0, 1.0);
    final elastic = scaleT == 1.0
        ? 1.0
        : math.pow(2, -10 * scaleT) *
                  math.sin((scaleT - 0.075) * (2 * math.pi) / 0.3) +
              1.0;
    scale = Vector2.all(elastic.toDouble());

    opacity = (time / 0.3).clamp(0.0, 1.0);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final textPainter = TextPainter(
      text: TextSpan(
        text: '🎉 YOU WIN! 🎉',
        style: TextStyle(
          color: Colors.greenAccent.withAlpha((opacity * 255).round()),
          fontSize: 48,
          fontWeight: FontWeight.bold,
          shadows: [
            Shadow(
              color: Colors.green.shade900.withAlpha((opacity * 150).round()),
              blurRadius: 8,
              offset: const Offset(2, 3),
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(-textPainter.width / 2, -textPainter.height / 2),
    );
  }
}
