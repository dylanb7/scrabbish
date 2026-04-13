import 'mixer_track.dart';

class TrackRef<T extends MixerTrack> {
  T? _track;
  void Function()? _onComplete;

  TrackRef.internal(this._track);

  T get track => _track!;

  Object get id => _track!.id;

  bool get isAlive => _track != null;

  void onComplete(void Function() callback) {
    _onComplete = callback;
  }

  void invalidate() {
    final cb = _onComplete;
    _track = null;
    _onComplete = null;
    cb?.call();
  }
}
