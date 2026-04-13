import 'package:flame/events.dart';
import 'package:flame/components.dart';
import 'package:flamegame/game.dart';
import 'package:flamegame/game_state/board_bloc/board_bloc.dart';
import 'package:flamegame/game_state/hand_bloc/hand_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flamegame/movable_tile_system/seeker_tile.dart';
import 'package:flamegame/movable_tile_system/tile_states.dart';
import 'package:flamegame/animation_system/animation_mixer.dart';
import 'package:flamegame/animation_system/track_ref.dart';
import 'package:flamegame/animations/letter_tile_animations.dart';
import 'package:flamegame/data/models/tile_model.dart';
import 'package:flamegame/ui_components/letter_target.dart';
import 'package:flamegame/ui_components/game_tray.dart';
import 'package:flamegame/ui_components/puzzle_board.dart';

class LetterTile extends SeekerTile<TileData>
    with
        DragCallbacks,
        TapCallbacks,
        DragGestureSeeker<TileData>,
        AnimationMixer,
        HasGameReference<Game> {
  bool isLocked = false;
  bool isSelected = false;
  bool isDiscardMode = false;

  late final TrackRef<BreatheTrack> _breathe;
  late final TrackRef<DragTrack> _drag;
  late final TrackRef<DragTiltTrack> _tilt;
  late final TrackRef<BoardMatchScaleTrack> _boardMatchScale;

  Vector2 get dragOffset => _drag.track.offset;
  void adjustDragOffset(Vector2 delta) => _drag.track.offset.add(delta);

  LetterTile({
    required TileData tile,
    super.position,
    super.size,
    super.scale,
    super.angle,
    super.anchor,
    super.priority,
  }) : super(data: tile);

  @override
  void onMount() {
    super.onMount();
    _breathe = addTrack(BreatheTrack());
    _drag = addTrack(DragTrack());
    _tilt = addTrack(DragTiltTrack());
    _boardMatchScale = addTrack(BoardMatchScaleTrack());

    if (isLocked) {
      snapTrackTo(_breathe, 0.0);
    }
  }

  @override
  void onTapUp(TapUpEvent event) {
    if (isLocked) return;

    if (parent is GameTray) {
      final wasSelected = game.handBloc.state.selectedTileIds.contains(data.id);

      game.handBloc.add(HandTileSelectionToggled(data));

      if (wasSelected) {
        broadcaster?.onSeekerEnd(this);
      } else if (!isDiscardMode) {
        broadcaster?.onSeekerStart(this);
      }
    } else if (parent is LetterTarget) {
      game.boardBloc.add(TileRetractedFromBoard(data));
      game.handBloc.add(TilesAddedToHand([data]));
      broadcaster?.onSeekerEnd(this);
    }
  }

  @override
  void startSeek() {
    if (isLocked) return;

    isSelected = false;
    isDiscardMode = false;

    // Don't call super.startSeek() — it mutates position directly,
    // which conflicts with AnimationMixer. We handle everything here.
    dragOrigin = logicalPosition.clone();
    dragState = SeekerMidSeek<TileData>();

    // IMPORTANT: Notify the tray BEFORE changing priority. The priority
    // change fires onChildrenChanged → reorders _logicalKids, so the
    // tray must capture the current slot ordering first.
    final p = parent;
    if (p is GameTray) {
      p.onTileDragStart(this);
    }

    priority += 100;
    broadcaster?.onSeekerStart(this);

    _drag.track.offset.setZero();
    fadeInTrack(_drag, duration: const Duration(milliseconds: 150));
    fadeInTrack(_tilt, duration: const Duration(milliseconds: 100));

    addTrack(
      SlideToSlotTrack(
        from: Vector2.zero(),
        to: Vector2.zero(),
        duration: Duration.zero,
      ),
    );

    addTrack(PickupScaleTrack());
  }

  @override
  void updateSeekBy(Vector2 delta) {
    if (isLocked) return;
    if (dragState is SeekerDormant<TileData>) return;

    // Don't call super.updateSeekBy(delta) — it does position.add(delta)
    // which is immediately overwritten by AnimationMixer. The drag track
    // offset is what actually moves the tile through the mixer pipeline.
    _drag.track.offset.add(delta);
    _tilt.track.applyDelta(delta.x);

    final p = parent;
    if (p is GameTray) {
      p.onTileDragUpdate(this, logicalPosition + _drag.track.offset);
    }

    checkIntersections();
    _updateScaleToMatchBoard();
  }

  void _updateScaleToMatchBoard() {
    final target = currentHoverTarget;
    final board = game.world.descendants().whereType<PuzzleBoard>().firstOrNull;

    bool overBoard = false;
    double boardTileSize = 80.0;

    if (board != null) {
      final absoluteCenter = absolutePositionOfAnchor(Anchor.center);
      final worldCenter = game.camera.viewfinder.transform.globalToLocal(
        absoluteCenter,
      );
      if (board.containsPoint(board.absoluteToLocal(worldCenter))) {
        overBoard = true;
        boardTileSize = board.tileSize;
      }
    }

    if (overBoard || (target != null && target is LetterTarget)) {
      final zoom = game.camera.viewfinder.zoom;
      final targetTileSize = target is LetterTarget
          ? target.size.x
          : boardTileSize;

      final targetOnScreenValue = targetTileSize * zoom;
      final myBaseValue = size.x;

      _boardMatchScale.track.targetScale = targetOnScreenValue / myBaseValue;
      fadeInTrack(
        _boardMatchScale,
        duration: const Duration(milliseconds: 150),
      );
    } else {
      fadeOutTrack(
        _boardMatchScale,
        duration: const Duration(milliseconds: 200),
      );
    }
  }

  @override
  void resolveDrop() {
    if (isLocked) return;

    fadeOutTrack(_drag, duration: const Duration(milliseconds: 200));
    fadeOutTrack(_tilt, duration: const Duration(milliseconds: 300));
    _tilt.track.settle();

    final target = currentHoverTarget;
    final bool valid =
        target != null && target is LetterTarget && target.accepts(this);

    super.resolveDrop();

    final p = parent;
    if (p is GameTray) {
      p.onTileDrop(this);
    }

    if (valid) {
      _drag.track.offset.setZero();
      _tilt.track.settle();

      triggerLock();

      game.boardBloc.add(TilePlacedOnBoard((target).gridPos, data));
      game.handBloc.add(TileRemovedFromHand(data));
    } else {
      triggerRetrace();
    }

    logicalPosition.setFrom(position);
  }

  void triggerRetrace() {
    final dragOffset = _drag.track.offset.clone();
    _drag.track.offset.setZero();
    fadeOutTrack(_drag, duration: const Duration(milliseconds: 0));
    fadeOutTrack(_tilt, duration: const Duration(milliseconds: 0));
    _tilt.track.settle();

    addTrack(
      RetraceTrack(
        origin: dragOffset,
        dest: Vector2.zero(),
        duration: const Duration(milliseconds: 285),
      ),
    );
  }

  void triggerLock() {
    isLocked = true;
    snapTrackTo(_breathe, 0.0);
    fadeOutTrack(_breathe, duration: const Duration(milliseconds: 600));
    addTrack(LockCelebrationTrack());
  }

  @override
  void renderState(Canvas canvas, SeekerState<TileData> state) {
    Color bgColor;
    double borderWidth = 3.0;

    switch (state) {
      case SeekerMidSeek<TileData>():
        bgColor = isLocked ? Colors.red.shade300 : Colors.blue.shade200;
        borderWidth = 3.5;
        break;
      case SeekerDormant<TileData>():
      case SeekerHoveredValid<TileData>():
      case SeekerHoveredInvalid<TileData>():
        bgColor = isLocked ? const Color(0xFFB8E6B8) : Colors.yellow.shade100;
        break;
    }

    Color borderColor = isLocked
        ? Colors.green.shade700
        : Colors.brown.shade800;
    if (isSelected && !isLocked) {
      if (isDiscardMode) {
        bgColor = const Color(0xFFFDE8E8);
        borderColor = const Color(0xFFEF4444);
        borderWidth = 4.0;
      } else {
        bgColor = const Color(0xFFE0F2FE);
        borderColor = const Color(0xFF38BDF8);
        borderWidth = 4.0;
      }
    }

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.x, size.y),
      const Radius.circular(10),
    );

    if (isSelected && !isLocked && state is! SeekerMidSeek) {
      final glowColor = isDiscardMode
          ? const Color(0x40EF4444)
          : const Color(0x4038BDF8);
      final glowRRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(-4, -4, size.x + 8, size.y + 8),
        const Radius.circular(12),
      );
      canvas.drawRRect(
        glowRRect,
        Paint()
          ..color = glowColor
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }

    if (state is SeekerMidSeek) {
      final shadowRRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(5, 8, size.x, size.y),
        const Radius.circular(10),
      );
      canvas.drawRRect(
        shadowRRect,
        Paint()
          ..color = Colors.black.withAlpha(50)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    } else {
      final shadowRRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(2, 3, size.x, size.y),
        const Radius.circular(10),
      );
      canvas.drawRRect(
        shadowRRect,
        Paint()..color = Colors.black.withAlpha(30),
      );
    }

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = bgColor
        ..style = PaintingStyle.fill,
    );

    canvas.drawRRect(
      rrect,
      Paint()
        ..color = borderColor
        ..strokeWidth = borderWidth
        ..style = PaintingStyle.stroke,
    );

    final textPainter = TextPainter(
      text: TextSpan(
        text: data.letter,
        style: TextStyle(
          color: isLocked ? Colors.green.shade900 : Colors.brown.shade900,
          fontSize: 36,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    textPainter.layout();
    textPainter.paint(
      canvas,
      Offset(
        (size.x - textPainter.width) / 2,
        (size.y - textPainter.height) / 2,
      ),
    );

    final pointsPainter = TextPainter(
      text: TextSpan(
        text: '${data.basePoints}',
        style: TextStyle(
          color: isLocked ? Colors.green.shade900 : Colors.brown.shade900,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );
    pointsPainter.layout();
    pointsPainter.paint(
      canvas,
      Offset(
        size.x - pointsPainter.width - 6,
        size.y - pointsPainter.height - 4,
      ),
    );

    if (data.letterMult is! NoTileMultiplier ||
        data.wordMult is! NoTileMultiplier) {
      final isWord = data.wordMult is! NoTileMultiplier;
      final label = isWord ? data.wordMult.label : data.letterMult.label;
      final badgeColor = _getBadgeColor(
        isWord ? data.wordMult : data.letterMult,
      );

      final badgePainter = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      badgePainter.layout();

      final badgeRect = Rect.fromLTWH(
        4,
        4,
        badgePainter.width + 4,
        badgePainter.height + 2,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(badgeRect, const Radius.circular(4)),
        Paint()..color = badgeColor,
      );

      badgePainter.paint(canvas, const Offset(6, 5));
    }
  }

  Color _getBadgeColor(TileMultiplier mult) {
    switch (mult) {
      case DoubleLetterTile():
        return Colors.blue.shade400;
      case TripleLetterTile():
        return Colors.blue.shade900;
      case DoubleWordTile():
        return Colors.pink.shade400;
      case TripleWordTile():
        return Colors.red.shade700;
      case NoTileMultiplier():
        return Colors.transparent;
    }
  }
}
