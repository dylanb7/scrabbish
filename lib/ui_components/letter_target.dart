import 'package:flame/components.dart';
import 'package:flamegame/data/models/board_model.dart';
import 'package:flamegame/data/models/tile_model.dart';
import 'package:flamegame/game.dart';
import 'package:flamegame/movable_tile_system/receiver_tile.dart';
import 'package:flamegame/movable_tile_system/seeker_tile.dart';
import 'package:flamegame/movable_tile_system/tile_states.dart';
import 'package:flamegame/animation_system/animation_mixer.dart';
import 'package:flamegame/animation_system/mixer_track.dart';
import 'package:flamegame/animation_system/track_ref.dart';

import 'package:flutter/material.dart';

class LetterTarget extends ReceiverTile<TileData>
    with AnimationMixer, HasGameReference<Game> {
  final GridPos gridPos;
  final bool isBlocked;

  late final TrackRef<ColorLerpTrack> _borderColor;
  late final TrackRef<ColorLerpTrack> _bgColor;
  late final TrackRef<ColorLerpTrack> _glowColor;

  final bool isStart;
  SlotModifier modifier;

  LetterTarget({
    required this.gridPos,
    this.isBlocked = false,
    this.isStart = false,
    this.modifier = SlotModifier.none,
    super.position,
    super.size,
    super.scale,
    super.angle,
    super.anchor,
    super.priority,
  });

  @override
  void onMount() {
    super.onMount();
    _borderColor = addTrack(
      ColorLerpTrack(
        'target_border',
        initial: Colors.grey.shade600,
        layer: 'target_border',
      ),
    );
    _bgColor = addTrack(
      ColorLerpTrack(
        'target_bg',
        initial: Colors.transparent,
        layer: 'target_bg',
      ),
    );
    _glowColor = addTrack(
      ColorLerpTrack(
        'target_glow',
        initial: Colors.transparent,
        layer: 'target_glow',
      ),
    );
  }

  @override
  bool accepts(SeekerTile<TileData> tile) {
    if (isBlocked) return false;

    if (piece != null) {
      final isCurrentMove = game.boardBloc.state.board.currentMove.containsKey(gridPos);
      if (!isCurrentMove) return false;

      if (tile.parent is! LetterTarget) return false;
    } else {
      // Check if within playable area
      final playable = game.boardBloc.state.playableArea;
      if (!playable.contains(gridPos)) return false;
    }
    return true;
  }

  @override
  void applyState(ReceiverState<TileData> state) {
    super.applyState(state);

    switch (state) {
      case ReceiverDormant<TileData>():
        _borderColor.track.lerpTo(
          isBlocked ? Colors.grey.shade900 : Colors.grey.shade600,
          duration: Duration(milliseconds: 250),
        );
        _bgColor.track.lerpTo(
          isBlocked ? Colors.black.withAlpha(50) : Colors.transparent,
          duration: Duration(milliseconds: 250),
        );
        _glowColor.track.lerpTo(Colors.transparent);
        break;
      case ReceiverPotential<TileData>():
        _borderColor.track.lerpTo(Colors.amber);
        _bgColor.track.lerpTo(Colors.amber.withAlpha(30));
        _glowColor.track.lerpTo(Colors.amber.withAlpha(50));
        break;
      case ReceiverHoveredValid<TileData>():
        _borderColor.track.lerpTo(Colors.green.shade400);
        _bgColor.track.lerpTo(Colors.green.withAlpha(60));
        _glowColor.track.lerpTo(Colors.green.withAlpha(70));
        break;
      case ReceiverHoveredInvalid<TileData>():
        _borderColor.track.lerpTo(Colors.red.shade400);
        _bgColor.track.lerpTo(Colors.red.withAlpha(40));
        _glowColor.track.lerpTo(Colors.red.withAlpha(50));
        break;
    }
  }

  void flashError() async {
    final targetColor = Colors.redAccent.shade400;

    _borderColor.track.lerpTo(
      targetColor,
      duration: const Duration(milliseconds: 100),
    );
    _glowColor.track.lerpTo(
      Colors.redAccent.withAlpha(100),
      duration: const Duration(milliseconds: 100),
    );

    await Future.delayed(const Duration(milliseconds: 400));
    if (!isMounted) return;

    _borderColor.track.lerpTo(
      isBlocked ? Colors.grey.shade900 : Colors.grey.shade600,
      duration: const Duration(milliseconds: 400),
    );
    _glowColor.track.lerpTo(
      Colors.transparent,
      duration: const Duration(milliseconds: 400),
    );
  }

  @override
  void renderState(Canvas canvas, ReceiverState<TileData> state) {
    final borderColor = _borderColor.track.value;
    final bgColor = _bgColor.track.value;
    final glowColor = _glowColor.track.value;

    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.x, size.y),
      const Radius.circular(10),
    );

    if ((glowColor.a * 255.0).round() > 2) {
      final glowRRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(-3, -3, size.x + 6, size.y + 6),
        const Radius.circular(12),
      );
      canvas.drawRRect(
        glowRRect,
        Paint()
          ..color = glowColor
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }

    if ((bgColor.a * 255.0).round() > 2) {
      canvas.drawRRect(
        rrect,
        Paint()
          ..color = bgColor
          ..style = PaintingStyle.fill,
      );
    }

    final isValid = state is ReceiverHoveredValid;
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = borderColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = isValid ? 4.5 : 3.0,
    );

    if (piece == null && !isBlocked) {
      if (isStart) {
        final textPainter = TextPainter(
          text: TextSpan(
            text: '★',
            style: TextStyle(
              color: borderColor.withAlpha(120),
              fontSize: size.x * 0.4,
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
    }

    // Show modifier label if not none
    if (piece == null && !isBlocked && modifier != SlotModifier.none) {
      final labelColor = _getModifierColor(modifier);
      final textPainter = TextPainter(
        text: TextSpan(
          text: modifier.label,
          style: TextStyle(
            color: labelColor,
            fontSize: size.x * 0.28,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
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
  }

  Color _getModifierColor(SlotModifier modifier) {
    if (modifier is DoubleLetterSlot || modifier is TripleLetterSlot) {
      return Colors.blueAccent.withAlpha(160);
    }
    if (modifier is DoubleWordSlot || modifier is TripleWordSlot) {
      return Colors.orangeAccent.withAlpha(160);
    }
    return Colors.grey.withAlpha(100);
  }
}
