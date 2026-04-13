import 'package:flamegame/data/models/board_model.dart';
import 'package:flamegame/data/models/deck_model.dart';
import 'package:flamegame/data/models/hand_model.dart';
import 'package:flamegame/data/models/tile_model.dart';
import 'package:flamegame/data/models/level_model.dart';
import 'package:flamegame/data/rules/game_rule.dart';
import 'package:flamegame/data/rules/move_resolution.dart';
import 'package:flamegame/data/repositories/word_repository.dart';

/// Contract for deck operations (draw pile + discard pile management).
///
/// Implementations own the [DeckModel] state internally.
/// Callers mutate via methods and read via [current].
abstract class IDeckRepository {
  /// The current cached deck state.
  DeckModel get current;

  /// Stream that fires after every mutation.
  Stream<DeckModel> get changes;

  /// Create and shuffle a new deck, replacing any existing state.
  Future<void> initialize({
    Map<String, int>? distribution,
    int? letterMultPercent,
    int? wordMultPercent,
  });

  /// Draw [count] tiles from the top of the draw pile.
  /// Returns the drawn tiles. Mutates internal state.
  Future<List<TileData>> drawTiles(int count);

  /// Move [tiles] to the discard pile.
  Future<void> discard(List<TileData> tiles);

  /// Shuffle the discard pile back into the draw pile.
  Future<void> recycleDiscard();

  /// Shuffle only the draw pile.
  Future<void> shuffle();
}

/// Contract for hand operations (the player's current tiles).
///
/// Implementations own the [HandModel] state internally.
abstract class IHandRepository {
  /// The current cached hand state.
  HandModel get current;

  /// Stream that fires after every mutation.
  Stream<HandModel> get changes;

  /// Replace the hand with [tiles], capped at [capacity].
  Future<void> deal(List<TileData> tiles, {int capacity});

  /// Append [tiles] to the hand.
  Future<void> addTiles(List<TileData> tiles);

  /// Remove a single [tile] by id.
  Future<void> removeTile(TileData tile);

  /// Move tile from [from] index to [to] index.
  Future<void> reorder(int from, int to);

  /// Randomize the hand order.
  Future<void> shuffle();

  /// Clear all tiles and return them.
  Future<List<TileData>> clear();
}

/// Contract for board operations (grid layout, tile placement, move tracking).
///
/// Implementations own the [BoardModel] state internally.
abstract class IBoardRepository {
  /// The current cached board state.
  BoardModel get current;

  /// Stream that fires after every mutation.
  Stream<BoardModel> get changes;

  /// Create the initial board layout.
  Future<void> initialize({List<PuzzleSlot>? layout});

  /// Place a [tile] at grid position [pos] in the current move.
  Future<void> placeTile(GridPos pos, TileData tile);

  /// Remove a [tile] from the current move. Returns the retracted tile if found.
  Future<TileData?> retractTile(TileData tile);

  /// Commit all tiles in the current move to permanent placements.
  Future<void> commitMove();

  /// Recall all tiles from the current move. Returns the recalled tiles.
  Future<List<TileData>> recallMove();

  /// Permanently update the modifier of a specific slot.
  Future<void> updateSlotModifier(GridPos pos, SlotModifier modifier);
}

/// Contract for word validation.
abstract class IWordRepository {
  /// Returns true if [word] is in the dictionary.
  Future<bool> isValidWord(String word);
}

/// Contract for game rules engines/repositories.
abstract class IRulesRepository {
  /// Resolves the move, validating constraints, dictionary checks, and scoring with modifiers.
  Future<MoveResolution> resolveMove(
    BoardModel board,
    Map<String, WordScoreData> words,
  );

  /// Checks if discarding is allowed based on active rules.
  bool canDiscard(int currentDiscards);

  /// Set the current active rules for a level
  void setRules(List<GameRule> rules);

  /// Get the current active rules
  List<GameRule> get activeRules;
}

/// Contract for loading levels and parsing YAML definitions.
abstract class ILevelRepository {
  Future<LevelModel> loadLevel(String levelId);
  List<PuzzleSlot> generateSlots(LevelModel level);
  List<GameRule> parseRules(List<String> ruleStrings);
}


