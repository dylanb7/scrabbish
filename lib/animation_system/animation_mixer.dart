import 'package:flame/components.dart';
import 'package:flutter/animation.dart';
import 'animation_manager.dart';
import 'mixer_track.dart';
import 'track_ref.dart';

mixin AnimationMixer on PositionComponent {
  final Vector2 logicalPosition = Vector2.zero();
  final Vector2 logicalScale = Vector2.all(1.0);
  double logicalAngle = 0.0;
  bool _initializedLayout = false;

  AnimationManager? _cachedManager;

  AnimationManager? get animationManager {
    if (_cachedManager != null) return _cachedManager;

    Component? current = parent;
    while (current != null) {
      for (final child in current.children) {
        if (child is AnimationManager) {
          _cachedManager = child;
          return child;
        }
      }
      current = current.parent;
    }
    return null;
  }

  TrackRef<T> addTrack<T extends MixerTrack>(T track) {
    return animationManager!.addTrack(this, track);
  }

  void mixVolume(
    Object trackOrRef, {
    required double to,
    Duration duration = const Duration(milliseconds: 200),
    Curve? curve,
  }) {
    final id = trackOrRef is TrackRef ? trackOrRef.id : trackOrRef;
    animationManager?.mixVolume(
      this,
      id,
      to: to,
      duration: duration,
      curve: curve,
    );
  }

  void fadeInTrack(
    Object trackOrRef, {
    Duration duration = const Duration(milliseconds: 200),
    Curve? curve,
  }) => mixVolume(trackOrRef, to: 1.0, duration: duration, curve: curve);

  void fadeOutTrack(
    Object trackOrRef, {
    Duration duration = const Duration(milliseconds: 200),
    Curve? curve,
  }) => mixVolume(trackOrRef, to: 0.0, duration: duration, curve: curve);

  void snapTrackTo(Object trackOrRef, double volume) =>
      mixVolume(trackOrRef, to: volume, duration: Duration.zero);

  @override
  void update(double dt) {
    super.update(dt);
    if (!_initializedLayout) {
      logicalPosition.setFrom(position);
      logicalScale.setFrom(scale);
      logicalAngle = angle;
      _initializedLayout = true;
    }

    _applyMixerState();
  }

  void _applyMixerState() {
    final mixer = animationManager?.mixerFor(this);
    if (mixer == null) return;

    Vector2 outPos = logicalPosition.clone();
    Vector2 outScale = logicalScale.clone();
    double outAngle = logicalAngle;

    for (final track in mixer.tracks) {
      final vol = track.duckedVolume;
      if (vol <= 0.0) continue;

      switch (track) {
        case PositionTrack p:
          outPos.add(p.evaluatePositionOffset() * vol);
        case ScaleTrack s:
          outScale.add(s.evaluateScaleOffset() * vol);
        case AngleTrack a:
          outAngle += a.evaluateAngleOffset() * vol;
        case CompositeTrack c:
          outPos.add(c.positionOffset * vol);
          outScale.add(c.scaleOffset * vol);
          outAngle += c.angleOffset * vol;
      }
    }

    position.setFrom(outPos);
    scale.setFrom(outScale);
    angle = outAngle;
  }
}
