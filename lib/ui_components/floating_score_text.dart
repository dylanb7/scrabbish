import 'package:flame/components.dart';
import 'package:flame/text.dart';
import 'package:flutter/material.dart';

import 'package:flamegame/animation_system/animation_mixer.dart';
import 'package:flamegame/animation_system/mixer_track.dart';

class FloatingScoreText extends PositionComponent with AnimationMixer {
  final String text;
  final Color color;
  final double startFontSize;
  final double endFontSize;
  final Duration duration;
  final Vector2 driftOffset;

  late final TextComponent _textComp;
  late final _FloatTrack _floatTrack;

  FloatingScoreText({
    required this.text,
    this.color = Colors.amberAccent,
    this.startFontSize = 24.0,
    this.endFontSize = 32.0,
    this.duration = const Duration(milliseconds: 800),
    Vector2? driftOffset,
    super.position,
  }) : driftOffset = driftOffset ?? Vector2(0, -60),
       super(anchor: Anchor.center);

  @override
  void onMount() {
    super.onMount();
    _textComp = TextComponent(
      text: text,
      textRenderer: TextPaint(
        style: TextStyle(
          color: color,
          fontSize: startFontSize,
          fontWeight: FontWeight.w900,
          letterSpacing: 1.2,
          shadows: [
            Shadow(
              color: Colors.black.withAlpha(200),
              blurRadius: 4,
              offset: const Offset(2, 2),
            ),
          ],
        ),
      ),
      anchor: Anchor.center,
    );
    add(_textComp);

    _floatTrack = _FloatTrack(
      duration: duration,
      driftOffset: driftOffset,
      startFontSize: startFontSize,
      endFontSize: endFontSize,
      onComplete: () => removeFromParent(),
    );
    addTrack(_floatTrack);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!isMounted) return;

    // Apply the float track values
    final p = _floatTrack.progress;
    final currentScale = 1.0 + (p * ((endFontSize / startFontSize) - 1.0));
    _textComp.scale = Vector2.all(currentScale);

    // Fade out over the second half of life
    final alpha = p > 0.5 ? (1.0 - (p - 0.5) * 2).clamp(0.0, 1.0) : 1.0;

    _textComp.textRenderer = TextPaint(
      style: TextStyle(
        color: color.withAlpha((alpha * 255).toInt()),
        fontSize: startFontSize,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.2,
        shadows: [
          Shadow(
            color: Colors.black.withAlpha((alpha * 200).toInt()),
            blurRadius: 4,
            offset: const Offset(2, 2),
          ),
        ],
      ),
    );
  }
}

class _FloatTrack extends PositionTrack with TransientTrack {
  double time = 0.0;
  final double _duration;
  final Vector2 driftOffset;
  final double startFontSize;
  final double endFontSize;
  final VoidCallback onComplete;

  _FloatTrack({
    required Duration duration,
    required this.driftOffset,
    required this.startFontSize,
    required this.endFontSize,
    required this.onComplete,
  }) : _duration = duration.inMicroseconds / 1000000.0,
       super('float', priority: AnimationPriority.celebration);

  @override
  bool get isFinished => _duration <= 0 ? true : time >= _duration;

  double get progress =>
      _duration <= 0 ? 1.0 : (time / _duration).clamp(0.0, 1.0);

  @override
  void updateLogic(double dt) {
    time += dt;
    if (isFinished) {
      onComplete();
    }
  }

  @override
  Vector2 evaluatePositionOffset() {
    final t = progress;
    // Ease out logic for floating up
    final eased = 1.0 - (1.0 - t) * (1.0 - t);
    return driftOffset * eased;
  }
}
