import 'dart:async';

import 'package:flamegame/data/models/board_model.dart';
import 'package:flamegame/data/models/tile_model.dart';
import 'package:flamegame/data/repositories/repository_interfaces.dart';

class BoardRepository implements IBoardRepository {
  BoardModel _board = BoardModel.empty();
  final _controller = StreamController<BoardModel>.broadcast();

  @override
  BoardModel get current => _board;

  @override
  Stream<BoardModel> get changes => _controller.stream;

  void _emit(BoardModel board) {
    _board = board;
    _controller.add(_board);
  }

  @override
  Future<void> initialize({List<PuzzleSlot>? layout}) async {
    if (layout != null) {
      _emit(BoardModel.empty().copyWith(layout: layout));
      return;
    }

    final half = 5 ~/ 2; // Default 5x5
    final slots = <PuzzleSlot>[];
    for (int y = -half; y <= half; y++) {
      for (int x = -half; x <= half; x++) {
        slots.add(PuzzleSlot(pos: GridPos(x, y), isStart: x == 0 && y == 0));
      }
    }
    _emit(BoardModel.empty().copyWith(layout: slots));
  }

  @override
  Future<void> placeTile(GridPos pos, TileData tile) async {
    final move = Map<GridPos, TileData>.from(_board.currentMove);
    
    GridPos? oldPos;
    move.removeWhere((k, v) {
      if (v.id == tile.id) {
        oldPos = k;
        return true;
      }
      return false;
    });

    final existingTile = move[pos];
    move[pos] = tile;
    
    if (existingTile != null && oldPos != null) {
      move[oldPos!] = existingTile;
    }
    
    _emit(_board.copyWith(currentMove: move));
  }

  @override
  Future<TileData?> retractTile(TileData tile) async {
    final move = Map<GridPos, TileData>.from(_board.currentMove);
    TileData? retracted;
    move.removeWhere((_, v) {
      if (v.id == tile.id) {
        retracted = v;
        return true;
      }
      return false;
    });
    _emit(_board.copyWith(currentMove: move));
    return retracted;
  }

  @override
  Future<void> commitMove() async {
    _emit(_board.copyWith(
      placedTiles: {..._board.placedTiles, ..._board.currentMove},
      currentMove: const {},
    ));
  }

  @override
  Future<List<TileData>> recallMove() async {
    final recalled = _board.currentMove.values.toList();
    _emit(_board.copyWith(currentMove: const {}));
    return recalled;
  }

  @override
  Future<void> updateSlotModifier(GridPos pos, SlotModifier modifier) async {
    final newLayout = _board.layout.map((slot) {
      if (slot.pos == pos) {
        return PuzzleSlot(
          pos: slot.pos,
          isBlocked: slot.isBlocked,
          isStart: slot.isStart,
          targetLetter: slot.targetLetter,
          modifier: modifier,
        );
      }
      return slot;
    }).toList();

    _emit(_board.copyWith(layout: newLayout));
  }
}
