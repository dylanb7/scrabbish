import 'package:flamegame/data/models/board_model.dart';
import 'package:flamegame/data/repositories/repository_interfaces.dart';
import 'package:flamegame/data/repositories/word_repository.dart';
import 'package:flamegame/data/rules/game_rule.dart';
import 'package:flamegame/data/rules/move_resolution.dart';

class RulesRepository implements IRulesRepository {
  final IWordRepository _wordRepository;
  List<GameRule> _rules = [];

  RulesRepository(this._wordRepository);

  @override
  List<GameRule> get activeRules => _rules;

  @override
  void setRules(List<GameRule> rules) {
    _rules = rules;
  }

  @override
  bool canDiscard(int currentDiscards) {
    for (final rule in _rules) {
      if (!rule.canDiscard(currentDiscards)) {
        return false;
      }
    }
    return true;
  }

  @override
  Future<MoveResolution> resolveMove(
    BoardModel board,
    Map<String, WordScoreData> words,
  ) async {
    // 1. Move Level Validation
    for (final rule in _rules) {
      final res = rule.validateMove(board, words);
      if (!res.isValid) {
        return MoveResolution.invalid(res);
      }
    }

    // 2. Dictionary & Word Level Validation
    final scoredWords = <ScoredWord>[];
    for (final entry in words.entries) {
      final wordData = entry.value;

      // Dictionary validation
      final isValidDict = await _wordRepository.isValidWord(wordData.str);
      if (!isValidDict) {
        return MoveResolution.invalid(
          ValidationResult.invalid(
            '${wordData.str} is not a valid word.',
            errorTiles: _findPlacedTilesForWord(board, wordData),
          ),
        );
      }

      // Rule word validation
      for (final rule in _rules) {
        final res = rule.validateWord(wordData);
        if (!res.isValid) {
          // If the rule didn't specify error tiles, assume the whole word is an error
          final tiles = res.errorTiles.isEmpty
              ? _findPlacedTilesForWord(board, wordData)
              : res.errorTiles;

          return MoveResolution.invalid(
            ValidationResult.invalid(res.errorMessage, errorTiles: tiles),
          );
        }
      }

      // Calculate initial score using Tile points and Board modifiers
      int wordScore = _calculateBaseWordScore(board, wordData);

      // Apply rule score modifiers
      final appliedRules = <String>[];
      for (final rule in _rules) {
        final newScore = rule.modifyWordScore(wordData, wordScore);
        if (newScore != wordScore) {
          appliedRules.add(rule.name);
          wordScore = newScore;
        }
      }

      scoredWords.add(
        ScoredWord(
          wordData: wordData,
          score: wordScore,
          appliedRules: appliedRules,
        ),
      );
    }

    // 3. Move Score Calculation
    int totalScore = 0;
    for (final sw in scoredWords) {
      totalScore += sw.score;
    }

    for (final rule in _rules) {
      totalScore = rule.modifyTotalScore(totalScore);
    }

    return MoveResolution(
      isValid: true,
      errorTiles: const [],
      scoredWords: scoredWords,
      totalScore: totalScore,
    );
  }

  int _calculateBaseWordScore(BoardModel board, WordScoreData wordData) {
    int score = 0;
    int wordMultipliers = 1;

    for (final tile in wordData.tiles) {
      int tileLetterMulti = 1;

      final placedPos = board.allTiles.entries
          .where((e) => e.value.id == tile.id)
          .map((e) => e.key)
          .firstOrNull;

      if (placedPos != null) {
        final slot = board.layout.where((s) => s.pos == placedPos).firstOrNull;
        if (slot != null && board.currentMove.containsKey(placedPos)) {
          // Apply puzzle slot modifier ONLY if placed this turn
          switch (slot.modifier) {
            case SlotModifier.doubleLetter:
              tileLetterMulti = 2;
              break;
            case SlotModifier.tripleLetter:
              tileLetterMulti = 3;
              break;
            case SlotModifier.doubleWord:
              wordMultipliers *= 2;
              break;
            case SlotModifier.tripleWord:
              wordMultipliers *= 3;
              break;
            case SlotModifier.none:
              break;
            case NoSlotModifier():
              break;
            case DoubleLetterSlot():
              tileLetterMulti = 2;
              break;
            case TripleLetterSlot():
              tileLetterMulti = 3;
              break;
            case DoubleWordSlot():
              wordMultipliers *= 2;
              break;
            case TripleWordSlot():
              wordMultipliers *= 3;
              break;
          }
        }
      }

      // Apply intrinsic tile modifiers
      final tileMultValue = tile.letterMult.value;

      score += (tile.basePoints * tileMultValue * tileLetterMulti);
      wordMultipliers *= tile.wordMult.value;
    }

    return score * wordMultipliers;
  }

  List<GridPos> _findPlacedTilesForWord(
    BoardModel board,
    WordScoreData wordData,
  ) {
    return wordData.tiles
        .map((t) {
          return board.currentMove.entries
              .where((e) => e.value.id == t.id)
              .map((e) => e.key)
              .firstOrNull;
        })
        .whereType<GridPos>()
        .toList();
  }
}
