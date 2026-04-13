import 'dart:ui';
import 'package:flame/camera.dart';
import 'package:flame/events.dart';
import 'package:flame/components.dart';
import 'package:flamegame/game.dart';
import 'tile_states.dart';
import 'movable_tile_system.dart';
import 'receiver_tile.dart';

abstract class SeekerTile<T> extends PositionComponent {
  final T data;
  SeekerState<T> dragState = SeekerDormant<T>();
  Vector2? dragOrigin;

  final void Function(Canvas canvas, SeekerState<T> state)? customRender;

  SeekerTile({
    required this.data,
    this.customRender,
    super.position,
    super.size,
    super.scale,
    super.angle,
    super.anchor,
    super.priority,
  });

  void renderState(Canvas canvas, SeekerState<T> state) {}

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    if (customRender != null) {
      customRender!(canvas, dragState);
    } else {
      renderState(canvas, dragState);
    }
  }

  ReceiverTile<T>? currentHoverTarget;

  MovableTileSystem? get systemComponent => findParent<MovableTileSystem>();

  TileEventHooks? get broadcaster {
    final s = systemComponent;
    return s is TileEventHooks ? s : null;
  }

  void startSeek() {
    dragOrigin = position.clone();
    dragState = SeekerMidSeek<T>();
    priority += 100;
    broadcaster?.onSeekerStart(this);
  }

  void updateSeekBy(Vector2 delta) {
    if (dragState is SeekerDormant<T>) return;

    position.add(delta);
    checkIntersections();
  }

  void updateSeekTo(Vector2 newPosition) {
    if (dragState is SeekerDormant<T>) return;

    position = newPosition.clone();
    checkIntersections();
  }

  void checkIntersections() {
    final target = findTarget();

    if (currentHoverTarget != target) {
      if (currentHoverTarget != null) {
        bool oldValid = currentHoverTarget!.accepts(this);
        currentHoverTarget!.applyState(
          oldValid ? ReceiverPotential<T>() : ReceiverDormant<T>(),
        );
      }
      currentHoverTarget = target;
    }

    if (target != null) {
      bool valid = target.accepts(this);
      dragState = valid
          ? SeekerHoveredValid<T>(target)
          : SeekerHoveredInvalid<T>(target);
      target.applyState(
        valid ? ReceiverHoveredValid<T>() : ReceiverHoveredInvalid<T>(),
      );
    } else {
      dragState = SeekerMidSeek<T>();
    }
  }

  void endSeek() {
    resolveDrop();
  }

  void cancelSeek() {
    resolveDrop();
  }

  ReceiverTile<T>? findTarget() {
    final sys = systemComponent;
    List<ReceiverTile> targets = sys?.receivers.toList() ?? [];

    if (targets.isEmpty) {
      final parentGame = findGame();
      if (parentGame != null) {
        targets = parentGame
            .descendants()
            .whereType<ReceiverTile<T>>()
            .toList();
      }
    }

    final game = findGame();
    final cam = game is Game ? game.camera : CameraComponent.currentCamera;

    // The tile's absolute position is in its own coordinate chain (viewport
    // space if in camera.viewport, or world space if in world). Targets may
    // be in a different coordinate space.
    final absoluteCenter = absolutePositionOfAnchor(Anchor.center);
    final tileInWorld = _isInWorld(this);

    final typedTargets = targets.whereType<ReceiverTile<T>>();

    for (final target in typedTargets.toList().reversed) {
      final targetInWorld = _isInWorld(target);

      Vector2 pointToCheck;
      if (tileInWorld == targetInWorld) {
        pointToCheck = absoluteCenter;
      } else if (targetInWorld && !tileInWorld) {
        // Tile in Viewport, Target in World
        pointToCheck = cam != null
            ? cam.viewfinder.transform.globalToLocal(absoluteCenter)
            : absoluteCenter;
      } else {
        // Tile in World, Target in Viewport
        pointToCheck = cam != null
            ? cam.viewfinder.transform.localToGlobal(absoluteCenter)
            : absoluteCenter;
      }

      if (_containsInSpace(target, pointToCheck)) {
        return target;
      }
    }
    return null;
  }

  bool _isInWorld(Component? c) {
    Component? current = c;
    while (current != null) {
      if (current is World) return true;
      if (current is Viewport) return false;
      current = current.parent;
    }
    return false;
  }

  /// Test if [point] is inside [target], working in the space appropriate
  /// for the target (World or Viewport).
  bool _containsInSpace(ReceiverTile<T> target, Vector2 point) {
    var local = point.clone();
    final chain = <PositionComponent>[];
    Component? c = target;
    while (c != null) {
      if (c is CameraComponent || c is World || c is Viewport) break;
      if (c is PositionComponent) chain.add(c);
      c = c.parent;
    }
    for (final comp in chain.reversed) {
      local = comp.toLocal(local);
    }
    return target.containsLocalPoint(local);
  }

  void resolveDrop() {
    priority -= 100;

    if (currentHoverTarget != null) {
      bool valid = currentHoverTarget!.accepts(this);
      if (valid) {
        final game = findGame();
        final cam = game is Game ? game.camera : CameraComponent.currentCamera;

        // Get the target's center in its own coordinate space
        final targetSpaceCenter = _positionInSpace(
          currentHoverTarget!,
          Anchor.center,
        );

        final targetInWorld = _isInWorld(currentHoverTarget!);
        final tileInWorld = _isInWorld(this);

        Vector2 targetGlobalPos;
        if (targetInWorld) {
          // Convert World units to Global (screen)
          targetGlobalPos = cam != null
              ? cam.viewfinder.transform.localToGlobal(targetSpaceCenter)
              : targetSpaceCenter;
        } else {
          // Already Global (viewport)
          targetGlobalPos = targetSpaceCenter;
        }

        final parentCoSys = parent;
        Vector2 finalPos;
        if (parentCoSys is PositionComponent) {
          if (tileInWorld) {
            // Need to convert Global back to World units for the parent
            final worldPos = cam != null
                ? cam.viewfinder.transform.globalToLocal(targetGlobalPos)
                : targetGlobalPos;
            finalPos = parentCoSys.absoluteToLocal(worldPos);
          } else {
            finalPos = parentCoSys.absoluteToLocal(targetGlobalPos);
          }
        } else {
          finalPos = targetGlobalPos;
        }

        position = finalPos;
        final myOffsetFromCenter = anchor.toVector2()
          ..multiply(size)
          ..sub(size / 2);
        position.add(myOffsetFromCenter);

        currentHoverTarget!.receiveTile(this);
        broadcaster?.onSeekerAccept(this, currentHoverTarget!);
      } else {
        if (dragOrigin != null) {
          position = dragOrigin!;
        }
        broadcaster?.onSeekerDecline(this);
      }
      currentHoverTarget = null;
    } else {
      if (dragOrigin != null) {
        position = dragOrigin!;
      }
      broadcaster?.onSeekerDecline(this);
    }
    dragState = SeekerDormant<T>();
    broadcaster?.onSeekerEnd(this);
  }

  /// Compute the position of [anchor] on [target] in its coordinate space
  /// (World or Viewport), walking up until a space boundary.
  Vector2 _positionInSpace(PositionComponent target, Anchor anchor) {
    var point = Vector2(anchor.x * target.size.x, anchor.y * target.size.y);
    Component? c = target;
    while (c != null) {
      if (c is CameraComponent || c is World || c is Viewport) break;
      if (c is PositionComponent) {
        point = c.positionOf(point);
      }
      c = c.parent;
    }
    return point;
  }
}

mixin DragGestureSeeker<T> on SeekerTile<T>, DragCallbacks {
  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    startSeek();
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);

    final parentComp = parent;
    if (parentComp is PositionComponent) {
      // localDelta provided by Flame is already divided by the component's scale.
      // To move the tile 1:1 with the mouse in the parent's coordinate space,
      // we multiply the localDelta back by the current scale.
      // This assumes the parent is unscaled (which is true for Viewport/World).
      final deltaInParent = event.localDelta.clone()..multiply(scale);
      updateSeekBy(deltaInParent);
    } else {
      // Fallback for non-positional parents
      updateSeekBy(event.localDelta);
    }
  }

  @override
  void onDragEnd(DragEndEvent event) {
    super.onDragEnd(event);
    endSeek();
  }

  @override
  void onDragCancel(DragCancelEvent event) {
    super.onDragCancel(event);
    cancelSeek();
  }
}

mixin OriginGhostRenderer<T> on SeekerTile<T> {
  @override
  void render(Canvas canvas) {
    if (dragState is! SeekerDormant<T> && dragOrigin != null) {
      final originPos = dragOrigin!;

      final offset = originPos - position;
      canvas.save();
      canvas.translate(offset.x, offset.y);
      renderGhost(canvas);
      canvas.restore();
    }

    super.render(canvas);
  }

  void renderGhost(Canvas canvas) {
    canvas.saveLayer(null, Paint()..color = const Color(0x66FFFFFF));
    renderState(canvas, SeekerDormant<T>());
    canvas.restore();
  }
}
