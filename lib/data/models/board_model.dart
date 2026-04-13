import 'package:equatable/equatable.dart';
import 'package:flamegame/data/models/tile_model.dart';
import 'package:flamegame/data/repositories/word_repository.dart';
import 'package:flamegame/data/rules/move_resolution.dart';

/// A position on the game grid.
class GridPos extends Equatable {
  final int x;
  final int y;

  const GridPos(this.x, this.y);

  @override
  List<Object?> get props => [x, y];

  @override
  String toString() => 'GridPos($x, $y)';
}

sealed class SlotModifier extends Equatable {
  final String label;

  const SlotModifier(this.label);

  ModifierResolution resolve(WordScoreData word, TileData tile);

  @override
  List<Object?> get props => [label];

  static const none = NoSlotModifier();
  static const doubleLetter = DoubleLetterSlot();
  static const tripleLetter = TripleLetterSlot();
  static const doubleWord = DoubleWordSlot();
  static const tripleWord = TripleWordSlot();
}

class NoSlotModifier extends SlotModifier {
  const NoSlotModifier() : super('none');
  @override
  ModifierResolution resolve(WordScoreData word, TileData tile) => const ModifierResolution();
}

class DoubleLetterSlot extends SlotModifier {
  const DoubleLetterSlot() : super('DL');
  @override
  ModifierResolution resolve(WordScoreData word, TileData tile) => const ModifierResolution(letterMultiplier: 2);
}

class TripleLetterSlot extends SlotModifier {
  const TripleLetterSlot() : super('TL');
  @override
  ModifierResolution resolve(WordScoreData word, TileData tile) => const ModifierResolution(letterMultiplier: 3);
}

class DoubleWordSlot extends SlotModifier {
  const DoubleWordSlot() : super('DW');
  @override
  ModifierResolution resolve(WordScoreData word, TileData tile) => const ModifierResolution(wordMultiplier: 2);
}

class TripleWordSlot extends SlotModifier {
  const TripleWordSlot() : super('TW');
  @override
  ModifierResolution resolve(WordScoreData word, TileData tile) => const ModifierResolution(wordMultiplier: 3);
}

/// A single slot definition in a puzzle layout.
class PuzzleSlot extends Equatable {
  final GridPos pos;
  final bool isBlocked;
  final bool isStart;
  final String? targetLetter;
  final SlotModifier modifier;

  const PuzzleSlot({
    required this.pos,
    this.isBlocked = false,
    this.isStart = false,
    this.targetLetter,
    this.modifier = SlotModifier.none,
  });

  @override
  List<Object?> get props => [pos, isBlocked, isStart, targetLetter, modifier];
}

/// Immutable snapshot of the board state.
class BoardModel extends Equatable {
  /// Tiles committed to the board from previous turns.
  final Map<GridPos, TileData> placedTiles;

  /// Tiles placed this turn but not yet committed.
  final Map<GridPos, TileData> currentMove;

  /// The full slot layout for the board.
  final List<PuzzleSlot> layout;

  const BoardModel({
    required this.placedTiles,
    required this.currentMove,
    required this.layout,
  });

  factory BoardModel.empty() =>
      const BoardModel(placedTiles: {}, currentMove: {}, layout: []);

  Map<GridPos, TileData> get allTiles => {...placedTiles, ...currentMove};

  BoardModel copyWith({
    Map<GridPos, TileData>? placedTiles,
    Map<GridPos, TileData>? currentMove,
    List<PuzzleSlot>? layout,
  }) {
    return BoardModel(
      placedTiles: placedTiles ?? this.placedTiles,
      currentMove: currentMove ?? this.currentMove,
      layout: layout ?? this.layout,
    );
  }

  Future<Map<String, WordScoreData>> detectWords(
    List<GridPos> newPlacements,
  ) async {
    final found = <String, WordScoreData>{};

    for (final pos in newPlacements) {
      final h = _wordAt(allTiles, pos, horizontal: true);
      if (h != null && h.str.length > 1) {
        final key = h.tiles.map((t) => t.id).join('-');
        found[key] = h;
      }

      final v = _wordAt(allTiles, pos, horizontal: false);
      if (v != null && v.str.length > 1) {
        final key = v.tiles.map((t) => t.id).join('-');
        found[key] = v;
      }
    }

    return found;
  }

  WordScoreData? _wordAt(
    Map<GridPos, TileData> tiles,
    GridPos start, {
    required bool horizontal,
  }) {
    int min = horizontal ? start.x : start.y;
    int max = min;

    bool has(int coord) => tiles.containsKey(
      horizontal ? GridPos(coord, start.y) : GridPos(start.x, coord),
    );

    while (has(min - 1)) min--;
    while (has(max + 1)) max++;
    if (min == max) return null;

    final wordTiles = <TileData>[];
    final buffer = StringBuffer();
    for (int i = min; i <= max; i++) {
      final p = horizontal ? GridPos(i, start.y) : GridPos(start.x, i);
      final t = tiles[p]!;
      wordTiles.add(t);
      buffer.write(t.letter);
    }

    return WordScoreData(buffer.toString(), wordTiles);
  }

  Set<GridPos> getPlayableArea() {
    final occupied = allTiles.keys.toSet();
    final validPositions =
        layout.where((s) => !s.isBlocked).map((s) => s.pos).toSet();

    if (currentMove.isEmpty) {
      if (placedTiles.isEmpty) {
        // First tile of the game — entire row and column of the start tile
        final startPos =
            layout.where((s) => s.isStart).map((s) => s.pos).firstOrNull ??
            const GridPos(0, 0);
        return validPositions
            .where((p) => p.x == startPos.x || p.y == startPos.y)
            .toSet();
      }
      // Has committed tiles — any valid unoccupied position (permissive start)
      return validPositions.difference(occupied);
    }

    final movePositions = currentMove.keys.toList();

    // Determine valid positions based on locked direction
    final Set<GridPos> playable;
    if (movePositions.length == 1) {
      // 1 tile placed — both row and column are still options
      final pos = movePositions.first;
      playable = validPositions
          .where((p) => p.x == pos.x || p.y == pos.y)
          .toSet();
    } else {
      // 2+ tiles — direction is locked
      final sameRow = movePositions.every((p) => p.y == movePositions.first.y);
      if (sameRow) {
        final y = movePositions.first.y;
        playable = validPositions.where((p) => p.y == y).toSet();
      } else {
        final x = movePositions.first.x;
        playable = validPositions.where((p) => p.x == x).toSet();
      }
    }

    playable.removeAll(occupied);
    return playable;
  }

  @override
  List<Object?> get props => [placedTiles, currentMove, layout];
}
