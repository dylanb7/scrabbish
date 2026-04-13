import 'package:flame/components.dart';
import 'package:flutter/animation.dart';
import 'mixer_track.dart';
import 'track_ref.dart';

class SignalMixer {
  final Object entity;
  final List<MixerTrack> tracks = [];
  final Map<Object, TrackRef> _refs = {};

  SignalMixer(this.entity);

  TrackRef<T> addTrack<T extends MixerTrack>(T track) {
    final oldRef = _refs.remove(track.id);
    oldRef?.invalidate();
    tracks.removeWhere((s) => s.id == track.id);

    tracks.add(track);
    final ref = TrackRef<T>.internal(track);
    _refs[track.id] = ref;
    return ref;
  }

  void mixVolume(
    Object id, {
    required double to,
    Duration duration = const Duration(milliseconds: 200),
    Curve? curve,
  }) {
    final s = getTrack(id);
    if (s != null) {
      s.fadeTo(to, duration: duration, ease: curve ?? Curves.easeOut);
    }
  }

  MixerTrack? getTrack(Object id) {
    for (final s in tracks) {
      if (s.id == id) return s;
    }
    return null;
  }

  T? getTrackAs<T extends MixerTrack>(Object id) {
    for (final s in tracks) {
      if (s.id == id && s is T) return s;
    }
    return null;
  }

  void update(double dt) {
    for (final s in tracks) {
      s.update(dt);
    }

    tracks.removeWhere((t) {
      if (t is TransientTrack && t.isFinished) {
        _refs.remove(t.id)?.invalidate();
        return true;
      }
      return false;
    });

    final layers = <Object>{};
    for (final t in tracks) {
      layers.add(t.layer);
    }

    for (final layer in layers) {
      final layerTracks = tracks.where((t) => t.layer == layer).toList();
      layerTracks.sort((a, b) => b.priority.compareTo(a.priority));

      double availableEnergy = 1.0;
      for (final s in layerTracks) {
        if (s.rawVolume > 0) {
          double allocate = s.rawVolume * availableEnergy;
          s.duckedVolume = allocate;
          availableEnergy -= allocate;
          if (availableEnergy < 0) availableEnergy = 0.0;
        } else {
          s.duckedVolume = 0.0;
        }
      }
    }
  }
}

class AnimationManager extends Component {
  final Map<Object, SignalMixer> _mixers = {};

  AnimationManager({super.children});

  SignalMixer mixerFor(Object entity) =>
      _mixers.putIfAbsent(entity, () => SignalMixer(entity));

  @override
  void update(double dt) {
    super.update(dt);
    for (final mixer in _mixers.values) {
      mixer.update(dt);
    }
  }

  TrackRef<T> addTrack<T extends MixerTrack>(Object entity, T track) {
    return mixerFor(entity).addTrack(track);
  }

  void mixVolume(
    Object entity,
    Object trackId, {
    required double to,
    Duration duration = const Duration(milliseconds: 200),
    Curve? curve,
  }) {
    mixerFor(
      entity,
    ).mixVolume(trackId, to: to, duration: duration, curve: curve);
  }
}
