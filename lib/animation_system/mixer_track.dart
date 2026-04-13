import 'package:flame/components.dart';
import 'package:flutter/animation.dart';

abstract final class AnimationLayers {
  static const String position = 'position';
  static const String scale = 'scale';
  static const String angle = 'angle';
  static const String composite = 'composite';
}

abstract final class AnimationPriority {
  static const int lowest = 0;
  static const int idle = 10;
  static const int move = 50;
  static const int layout = 60;
  static const int interaction = 90;
  static const int drag = 100;
  static const int focus = 150;
  static const int celebration = 200;
  static const int highest = 1000;
}

abstract final class AnimationVolume {
  static const double muted = 0.0;
  static const double full = 1.0;
}

abstract class MixerTrack {
  final Object id;
  final Object layer;
  final int priority;

  double rawVolume = 1.0;
  double duckedVolume = 1.0;

  double _startVolume = 1.0;
  double _targetVolume = 1.0;
  double _fadeTime = 0.0;
  double _fadeDuration = 0.0;
  Curve curve = Curves.linear;

  MixerTrack(
    this.id, {
    this.layer = AnimationLayers.composite,
    this.priority = AnimationPriority.lowest,
    double initialVolume = AnimationVolume.full,
  }) {
    rawVolume = initialVolume;
    _startVolume = initialVolume;
    _targetVolume = initialVolume;
  }

  void fadeTo(
    double target, {
    Duration duration = const Duration(milliseconds: 200),
    Curve ease = Curves.easeOut,
  }) {
    _startVolume = rawVolume;
    _targetVolume = target;
    _fadeDuration = duration.inMicroseconds / 1000000.0;
    _fadeTime = 0.0;
    curve = ease;
    if (_fadeDuration <= 0) {
      rawVolume = target;
    }
  }

  void update(double dt) {
    if (_fadeDuration > 0 && _fadeTime < _fadeDuration) {
      _fadeTime += dt;
      if (_fadeTime >= _fadeDuration) {
        rawVolume = _targetVolume;
        _fadeDuration = 0.0;
      } else {
        final t = curve.transform(_fadeTime / _fadeDuration);
        rawVolume = _startVolume + (_targetVolume - _startVolume) * t;
      }
    }
    updateLogic(dt);
  }

  void updateLogic(double dt) {}
}

abstract class PositionTrack extends MixerTrack {
  PositionTrack(super.id, {super.priority, super.initialVolume})
    : super(layer: AnimationLayers.position);
  Vector2 evaluatePositionOffset();
}

abstract class ScaleTrack extends MixerTrack {
  ScaleTrack(super.id, {super.priority, super.initialVolume})
    : super(layer: AnimationLayers.scale);
  Vector2 evaluateScaleOffset();
}

abstract class AngleTrack extends MixerTrack {
  AngleTrack(super.id, {super.priority, super.initialVolume})
    : super(layer: AnimationLayers.angle);
  double evaluateAngleOffset();
}

abstract class CompositeTrack extends MixerTrack {
  CompositeTrack(super.id, {super.priority, super.initialVolume})
    : super(layer: AnimationLayers.composite);
  Vector2 get positionOffset => Vector2.zero();
  Vector2 get scaleOffset => Vector2.zero();
  double get angleOffset => 0.0;
}

abstract class SignalTrack extends MixerTrack {
  SignalTrack(
    super.id, {
    required super.layer,
    super.priority,
    super.initialVolume,
  });

  double evaluate();

  double get value => evaluate() * duckedVolume;
}

abstract class ColorTrack extends MixerTrack {
  ColorTrack(
    super.id, {
    super.layer = 'color',
    super.priority,
    super.initialVolume,
  });

  Color evaluate();

  Color get value {
    final c = evaluate();
    return c.withAlpha(
      ((c.a * 255.0).round().clamp(0, 255) * duckedVolume).round(),
    );
  }
}

class ColorLerpTrack extends ColorTrack {
  Color _current;
  Color _start;
  Color _targetColor;
  double _lerpTime = 0;
  double _lerpDuration = 0;
  Curve _curve = Curves.easeOut;

  ColorLerpTrack(
    super.id, {
    required Color initial,
    super.layer,
    super.priority,
    super.initialVolume,
  }) : _current = initial,
       _start = initial,
       _targetColor = initial;

  void lerpTo(
    Color target, {
    Duration duration = const Duration(milliseconds: 200),
    Curve curve = Curves.easeOut,
  }) {
    _start = _current;
    _targetColor = target;
    _lerpDuration = duration.inMicroseconds / 1000000.0;
    _lerpTime = 0;
    _curve = curve;
  }

  @override
  Color evaluate() => _current;

  @override
  void updateLogic(double dt) {
    if (_lerpDuration > 0 && _lerpTime < _lerpDuration) {
      _lerpTime += dt;
      if (_lerpTime >= _lerpDuration) {
        _current = _targetColor;
        _lerpDuration = 0;
      } else {
        final t = _curve.transform((_lerpTime / _lerpDuration).clamp(0.0, 1.0));
        _current = Color.lerp(_start, _targetColor, t)!;
      }
    }
  }
}

mixin TransientTrack on MixerTrack {
  bool get isFinished;
}
