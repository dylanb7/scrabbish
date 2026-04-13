import 'package:flame/components.dart';
import 'package:flamegame/animation_system/mixer_track.dart';
import 'dart:math' as math;

class BreatheTrack extends CompositeTrack {
  double time = 0.0;
  final Vector2 posOffset = Vector2.zero();
  final Vector2 scOffset = Vector2.zero();

  BreatheTrack()
    : super(
        'breathe',
        priority: AnimationPriority.idle,
        initialVolume: AnimationVolume.full,
      );

  @override
  Vector2 get positionOffset => posOffset;
  @override
  Vector2 get scaleOffset => scOffset;

  @override
  void updateLogic(double dt) {
    time += dt;
    scOffset.setValues(0.04 * math.sin(time * 2), 0.04 * math.sin(time * 2));
    posOffset.setValues(0, 3.0 * math.cos(time * 1.5));
  }
}

class DragTrack extends PositionTrack {
  final Vector2 offset = Vector2.zero();
  DragTrack()
    : super(
        'drag',
        priority: AnimationPriority.drag,
        initialVolume: AnimationVolume.muted,
      );

  @override
  Vector2 evaluatePositionOffset() => offset;
}

class RetraceTrack extends PositionTrack with TransientTrack {
  final Vector2 origin;
  final Vector2 dest;
  final double _duration;
  double _time = 0.0;

  RetraceTrack({
    required this.origin,
    required this.dest,
    Duration duration = const Duration(milliseconds: 285),
    super.priority = AnimationPriority.move,
  }) : _duration = duration.inMicroseconds / 1000000.0,
       super('retrace');

  @override
  bool get isFinished => _duration <= 0 ? true : _time >= _duration;

  @override
  void updateLogic(double dt) {
    if (_time < _duration) {
      _time += dt;
      if (_time > _duration) _time = _duration;
    }
  }

  @override
  Vector2 evaluatePositionOffset() {
    final t = _duration <= 0 ? 1.0 : (_time / _duration).clamp(0.0, 1.0);
    final eased = 1.0 - math.pow(1.0 - t, 3).toDouble();
    return origin.clone()..add((dest - origin) * eased);
  }
}

class SlideToSlotTrack extends PositionTrack with TransientTrack {
  final Vector2 from;
  final Vector2 to;
  final double _duration;
  double _time = 0.0;

  SlideToSlotTrack({
    required this.from,
    required this.to,
    Duration duration = const Duration(milliseconds: 250),
  }) : _duration = duration.inMicroseconds / 1000000.0,
       super('slide_to_slot', priority: AnimationPriority.layout);

  @override
  bool get isFinished => _duration <= 0 ? true : _time >= _duration;

  @override
  void updateLogic(double dt) {
    _time += dt;
    if (_time > _duration) _time = _duration;
  }

  @override
  Vector2 evaluatePositionOffset() {
    final t = _duration <= 0 ? 1.0 : (_time / _duration).clamp(0.0, 1.0);
    // Smooth ease-out cubic
    final eased = 1.0 - math.pow(1.0 - t, 3).toDouble();
    return from.clone()..add((to - from) * eased);
  }
}

class PickupScaleTrack extends ScaleTrack with TransientTrack {
  double time = 0.0;
  final double popAmount;
  final double _popDurationSeconds;

  PickupScaleTrack({
    this.popAmount = 0.15,
    Duration popDuration = const Duration(milliseconds: 250),
  }) : _popDurationSeconds = popDuration.inMicroseconds / 1000000.0,
       super('pickup_scale', priority: AnimationPriority.interaction);

  @override
  bool get isFinished =>
      _popDurationSeconds <= 0 ? true : time >= _popDurationSeconds;

  @override
  void updateLogic(double dt) {
    time += dt;
  }

  @override
  Vector2 evaluateScaleOffset() {
    final t = _popDurationSeconds <= 0
        ? 1.0
        : (time / _popDurationSeconds).clamp(0.0, 1.0);
    // Quick pop up then settle back: sin curve over [0, π]
    final pop = math.sin(t * math.pi) * popAmount;
    return Vector2.all(pop);
  }
}

class DragTiltTrack extends AngleTrack {
  double targetTilt = 0.0;
  double currentTilt = 0.0;
  final double maxTilt;
  final double smoothing;

  DragTiltTrack({this.maxTilt = 0.15, this.smoothing = 10.0})
    : super(
        'drag_tilt',
        priority: AnimationPriority.interaction,
        initialVolume: AnimationVolume.muted,
      );

  void applyDelta(double dx) {
    targetTilt = (dx * 0.01).clamp(-maxTilt, maxTilt);
  }

  void settle() {
    targetTilt = 0.0;
  }

  @override
  void updateLogic(double dt) {
    currentTilt +=
        (targetTilt - currentTilt) * (smoothing * dt).clamp(0.0, 1.0);

    targetTilt *= math.pow(0.05, dt).toDouble();
  }

  @override
  double evaluateAngleOffset() => currentTilt;
}

class LockCelebrationTrack extends CompositeTrack with TransientTrack {
  double time = 0.0;
  final double _duration;
  final double scaleAmount;

  LockCelebrationTrack({
    Duration duration = const Duration(milliseconds: 400),
    this.scaleAmount = 0.2,
  }) : _duration = duration.inMicroseconds / 1000000.0,
       super(
         'lock_celebration',
         priority: AnimationPriority.celebration,
         initialVolume: AnimationVolume.full,
       );

  @override
  bool get isFinished => _duration <= 0 ? true : time >= _duration;

  final Vector2 _scaleOffset = Vector2.zero();
  final Vector2 _posOffset = Vector2.zero();

  @override
  Vector2 get positionOffset => _posOffset;
  @override
  Vector2 get scaleOffset => _scaleOffset;

  @override
  void updateLogic(double dt) {
    time += dt;
    final t = _duration <= 0 ? 1.0 : (time / _duration).clamp(0.0, 1.0);
    final pop = math.sin(t * math.pi) * scaleAmount * (1.0 - t * 0.5);
    _scaleOffset.setValues(pop, pop);
    _posOffset.setValues(0, -8.0 * math.sin(t * math.pi));
  }
}

class BoardMatchScaleTrack extends ScaleTrack {
  double targetScale = 1.0;
  double currentScale = 1.0;
  final double smoothing;

  BoardMatchScaleTrack({this.smoothing = 12.0})
    : super(
        'board_match',
        priority: AnimationPriority.interaction,
        initialVolume: AnimationVolume.muted,
      );

  @override
  void updateLogic(double dt) {
    currentScale +=
        (targetScale - currentScale) * (smoothing * dt).clamp(0.0, 1.0);
  }

  @override
  Vector2 evaluateScaleOffset() => Vector2.all(currentScale - 1.0);
}

class InvalidWordTrack extends PositionTrack with TransientTrack {
  double time = 0.0;
  final double _duration;
  final double shakeIntensity;

  InvalidWordTrack({
    Duration duration = const Duration(milliseconds: 350),
    this.shakeIntensity = 4.0,
  }) : _duration = duration.inMicroseconds / 1000000.0,
       super(
         'invalid_word',
         priority: AnimationPriority.celebration,
         initialVolume: AnimationVolume.full,
       );

  @override
  bool get isFinished => _duration <= 0 ? true : time >= _duration;

  @override
  void updateLogic(double dt) {
    time += dt;
  }

  @override
  Vector2 evaluatePositionOffset() {
    final t = _duration <= 0 ? 1.0 : (time / _duration).clamp(0.0, 1.0);
    final envelope = math.pow(1.0 - t, 2).toDouble();
    final shake = math.sin(t * math.pi * 6) * shakeIntensity * envelope;
    return Vector2(shake, 0);
  }
}

class ScoredLetterTrack extends CompositeTrack with TransientTrack {
  double _time = 0.0;
  final double _duration;
  final double scaleAmount;
  final double delaySeconds;

  ScoredLetterTrack({
    Duration duration = const Duration(milliseconds: 200),
    Duration delay = Duration.zero,
    this.scaleAmount = 0.35,
  }) : _duration = duration.inMicroseconds / 1000000.0,
       delaySeconds = delay.inMicroseconds / 1000000.0,
       super(
         'scored_letter',
         priority: AnimationPriority.celebration,
         initialVolume: AnimationVolume.full,
       );

  @override
  bool get isFinished =>
      _duration <= 0 ? true : _time >= (_duration + delaySeconds);

  final Vector2 _scaleOffset = Vector2.zero();
  final Vector2 _posOffset = Vector2.zero();

  @override
  Vector2 get positionOffset => _posOffset;
  @override
  Vector2 get scaleOffset => _scaleOffset;

  @override
  void updateLogic(double dt) {
    _time += dt;
    if (_time < delaySeconds) return;

    final activeTime = _time - delaySeconds;
    final t = _duration <= 0 ? 1.0 : (activeTime / _duration).clamp(0.0, 1.0);

    final pop =
        math.sin(t * math.pi) * scaleAmount * math.pow(1.0 - t, 2).toDouble();
    _scaleOffset.setValues(pop, pop);

    _posOffset.setValues(0, -12.0 * math.sin(t * math.pi));
  }
}

class MultiplierImpactTrack extends CompositeTrack with TransientTrack {
  double time = 0.0;
  final double _duration;
  final double scaleAmount;
  final double shakeIntensity;

  MultiplierImpactTrack({
    Duration duration = const Duration(milliseconds: 500),
    this.scaleAmount = 0.6,
    this.shakeIntensity = 8.0,
  }) : _duration = duration.inMicroseconds / 1000000.0,
       super(
         'multiplier_impact',
         priority: AnimationPriority.celebration,
         initialVolume: AnimationVolume.full,
       );

  @override
  bool get isFinished => _duration <= 0 ? true : time >= _duration;

  final Vector2 _scaleOffset = Vector2.zero();
  final Vector2 _posOffset = Vector2.zero();

  @override
  Vector2 get positionOffset => _posOffset;
  @override
  Vector2 get scaleOffset => _scaleOffset;

  @override
  void updateLogic(double dt) {
    time += dt;
    final t = _duration <= 0 ? 1.0 : (time / _duration).clamp(0.0, 1.0);

    final pop = math.sin(t * math.pi) * scaleAmount * (1.0 - t);
    _scaleOffset.setValues(pop, pop);

    final rumble =
        math.sin(t * math.pi * 15) *
        shakeIntensity *
        math.pow(1.0 - t, 3).toDouble();
    _posOffset.setValues(rumble, rumble * 0.5);
  }
}
