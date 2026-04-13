import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flamegame/data/models/consumable_model.dart';
import 'package:flamegame/game.dart';
import 'package:flamegame/game_state/bloc/spelldrifter_bloc.dart';
import 'package:flamegame/movable_tile_system/seeker_tile.dart';
import 'package:flamegame/movable_tile_system/tile_states.dart';
import 'package:flamegame/ui_components/letter_target.dart';
import 'package:flutter/material.dart';

class ConsumableComponent extends SeekerTile<Object>
    with DragCallbacks, HasGameReference<Game> {
  final ConsumableItem item;

  ConsumableComponent({
    required this.item,
    super.position,
    super.size,
    super.scale,
    super.angle,
    super.anchor,
    super.priority,
  }) : super(data: item);

  // ── Drag lifecycle ────────────────────────────────────────────────────
  // We bypass the built-in SeekerTile/DragGestureSeeker pipeline entirely
  // because its generic intersection system (SeekerTile<Object> vs
  // ReceiverTile<TileData>) causes a runtime TypeError. Instead we do
  // simple position-based dragging and manual hit-testing in resolveDrop.

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    dragOrigin = position.clone();
    dragState = SeekerMidSeek<Object>();
    priority += 100;
    broadcaster?.onSeekerStart(this);
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (dragState is SeekerDormant<Object>) return;
    position.add(event.localDelta);
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    resolveDrop();
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    resolveDrop();
  }

  @override
  void resolveDrop() {
    priority -= 100;

    // Manually find the LetterTarget under the consumable.
    LetterTarget? hitTarget;

    final absoluteCenter = absolutePositionOfAnchor(Anchor.center);
    // ConsumableComponent lives in the viewport; targets live in the world.
    final cam = game.camera;
    final worldPoint = cam.viewfinder.transform.globalToLocal(absoluteCenter);

    for (final target in game.receivers.whereType<LetterTarget>().toList().reversed) {
      final localPoint = target.absoluteToLocal(worldPoint);
      if (target.containsLocalPoint(localPoint) && !target.isBlocked) {
        hitTarget = target;
        break;
      }
    }

    if (hitTarget != null) {
      game.bloc.add(ConsumableApplied(hitTarget.gridPos, item));
      broadcaster?.onSeekerAccept(this, hitTarget as dynamic);
      broadcaster?.onSeekerEnd(this);
      removeFromParent();
    } else {
      if (dragOrigin != null) {
        position = dragOrigin!;
      }
      broadcaster?.onSeekerDecline(this);
      broadcaster?.onSeekerEnd(this);
    }

    dragState = SeekerDormant<Object>();
  }

  // ── Rendering ─────────────────────────────────────────────────────────

  @override
  void renderState(Canvas canvas, SeekerState<Object> state) {
    final isHovered = state is SeekerHoveredValid;
    final isDragging = state is SeekerMidSeek || isHovered;

    final bgColor = _getConsumableColor(item);
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.x, size.y),
      Radius.circular(size.x * 0.2),
    );

    // Glow if dragging
    if (isDragging) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-4, -4, size.x + 8, size.y + 8),
          Radius.circular(size.x * 0.25),
        ),
        Paint()
          ..color = bgColor.withAlpha(80)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }

    // Main body
    canvas.drawRRect(
      rrect,
      Paint()..color = bgColor,
    );

    // Border
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = Colors.white.withAlpha(100)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isHovered ? 4.0 : 2.0,
    );

    // Label
    final textPainter = TextPainter(
      text: TextSpan(
        text: item.modifier.label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        size.x / 2 - textPainter.width / 2,
        size.y / 2 - textPainter.height / 2,
      ),
    );
  }

  Color _getConsumableColor(ConsumableItem item) {
    if (item.modifier.label.contains('W')) {
      return Colors.orangeAccent.shade700;
    }
    return Colors.blueAccent.shade700;
  }
}
