import 'package:flame/components.dart';
import 'package:flame_bloc/flame_bloc.dart';

import 'package:flamegame/data/models/board_model.dart';
import 'package:flamegame/game_state/board_bloc/board_bloc.dart';

import 'package:flamegame/ui_components/letter_target.dart';
import 'package:flamegame/ui_components/letter_tile.dart';

class PuzzleBoard extends PositionComponent
    with FlameBlocListenable<BoardBloc, BoardState> {
  final double tileSize;
  final double gap;

  PuzzleBoard({
    this.tileSize = 80,
    this.gap = 5,
    super.position,
    super.anchor = Anchor.center,
  }) {
    _buildGrid([]);
  }

  final Map<GridPos, LetterTarget> _targets = {};

  @override
  bool listenWhen(BoardState previousState, BoardState newState) {
    return previousState.board != newState.board;
  }

  @override
  void onInitialState(BoardState state) {
    onNewState(state);
  }

  @override
  void onNewState(BoardState state) {
    if (_targets.isEmpty && state.board.layout.isNotEmpty) {
      _buildGrid(state.board.layout);
    }
    _syncBoard(state.board);
  }

  void _buildGrid(List<PuzzleSlot> layout) {
    removeAll(children);
    _targets.clear();

    final step = tileSize + gap;
    if (layout.isNotEmpty) {
      final minX = layout
          .map((s) => s.pos.x.toDouble())
          .reduce((a, b) => a < b ? a : b);
      final maxX = layout
          .map((s) => s.pos.x.toDouble())
          .reduce((a, b) => a > b ? a : b);
      final minY = layout
          .map((s) => s.pos.y.toDouble())
          .reduce((a, b) => a < b ? a : b);
      final maxY = layout
          .map((s) => s.pos.y.toDouble())
          .reduce((a, b) => a > b ? a : b);

      final totalWidth = (maxX - minX + 1) * step;
      final totalHeight = (maxY - minY + 1) * step;
      size = Vector2(totalWidth, totalHeight);

      position.setValues(0, 0);
      anchor = Anchor.center;

      for (final slot in layout) {
        final pos = slot.pos;
        final localX = (pos.x - minX + 0.5) * step;
        final localY = (pos.y - minY + 0.5) * step;

        final target = LetterTarget(
          gridPos: pos,
          isBlocked: slot.isBlocked,
          isStart: slot.isStart,
          modifier: slot.modifier,
          size: Vector2.all(tileSize),
          position: Vector2(localX, localY),
          anchor: Anchor.center,
        );
        add(target);
        _targets[pos] = target;
      }
    }
  }

  void _syncBoard(BoardModel boardModel) {
    final activePositions = boardModel.allTiles;

    for (final entry in _targets.entries) {
      final pos = entry.key;
      final target = entry.value;

      final tileData = activePositions[pos];
      final currentTile = target.children.whereType<LetterTile>().firstOrNull;

      final slot = boardModel.layout.where((s) => s.pos == pos).firstOrNull;
      if (slot != null && target.modifier != slot.modifier) {
        target.modifier = slot.modifier;
      }

      if (tileData == null) {
        if (currentTile != null) {
          currentTile.removeFromParent();
          target.piece = null;
        }
      } else {
        if (currentTile == null || currentTile.data.id != tileData.id) {
          currentTile?.removeFromParent();

          final tile = LetterTile(
            tile: tileData,
            size: target.size * 0.85,
            position: target.size / 2,
            anchor: Anchor.center,
          );

          if (boardModel.placedTiles.containsKey(pos)) {
            tile.isLocked = true;
          }

          target.add(tile);
          target.piece = tileData;
        } else {
          final shouldBeLocked = boardModel.placedTiles.containsKey(pos);
          if (currentTile.isLocked != shouldBeLocked) {
            currentTile.isLocked = shouldBeLocked;
            if (shouldBeLocked) {
              currentTile.triggerLock();
            }
          }
        }
      }
    }
  }
}
