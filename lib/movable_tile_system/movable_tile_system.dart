import 'package:flame/components.dart';
import 'seeker_tile.dart';
import 'receiver_tile.dart';
import 'tile_states.dart';

mixin MovableTileSystem on Component {
  final List<ReceiverTile> receivers = [];

  void registerReceiver(ReceiverTile receiver) {
    receivers.add(receiver);
  }

  void unregisterReceiver(ReceiverTile receiver) {
    receivers.remove(receiver);
  }
}

enum BroadcastEvent { onStart, onEnd, onAccept, onDecline }

mixin TileEventHooks on MovableTileSystem {
  Set<BroadcastEvent> activeBroadcasts = {
    BroadcastEvent.onStart,
    BroadcastEvent.onEnd,
    BroadcastEvent.onAccept,
    BroadcastEvent.onDecline,
  };

  void onSeekerStart<T>(SeekerTile<T> seeker) {
    if (!activeBroadcasts.contains(BroadcastEvent.onStart)) return;
    for (final target in receivers.whereType<ReceiverTile<T>>()) {
      if (target.accepts(seeker)) {
        target.applyState(ReceiverPotential<T>());
      }
    }
  }

  void onSeekerEnd<T>(SeekerTile<T> seeker) {
    if (!activeBroadcasts.contains(BroadcastEvent.onEnd)) return;
    for (final target in receivers) {
      if (target is ReceiverTile<T>) {
        target.applyState(ReceiverDormant<T>());
      }
    }
  }

  void onSeekerAccept<T>(SeekerTile<T> seeker, ReceiverTile<T> target) {
    // Optional hook for subclassing
  }

  void onSeekerDecline<T>(SeekerTile<T> seeker) {
    // Optional hook for subclassing
  }
}
