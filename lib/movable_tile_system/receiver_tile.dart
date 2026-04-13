import 'dart:ui';
import 'package:flame/components.dart';
import 'tile_states.dart';
import 'seeker_tile.dart';
import 'movable_tile_system.dart';

abstract class ReceiverTile<T> extends PositionComponent {
  T? piece;
  ReceiverState<T> targetState = ReceiverDormant<T>();

  final void Function(Canvas canvas, ReceiverState<T> state)? customRender;

  ReceiverTile({
    this.customRender,
    super.position,
    super.size,
    super.scale,
    super.angle,
    super.anchor,
    super.priority,
  });

  MovableTileSystem? get _system => findParent<MovableTileSystem>();

  @override
  void onMount() {
    super.onMount();
    _system?.registerReceiver(this);
  }

  @override
  void onRemove() {
    _system?.unregisterReceiver(this);
    super.onRemove();
  }

  bool accepts(SeekerTile<T> tile) => true;

  void applyState(ReceiverState<T> state) {
    targetState = state;
  }

  void receiveTile(SeekerTile<T> tile) {
    piece = tile.data;
  }

  void renderState(Canvas canvas, ReceiverState<T> state) {}

  @override
  void render(Canvas canvas) {
    if (customRender != null) {
      customRender!(canvas, targetState);
    } else {
      renderState(canvas, targetState);
    }
    super.render(canvas);
  }
}
