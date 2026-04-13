import 'package:flamegame/data/models/board_model.dart';
import 'package:flamegame/data/rules/move_resolution.dart';
import 'package:flamegame/data/repositories/word_repository.dart';

/// An interface for all rules, constraints, and relics in the game.
abstract class GameRule {
  const GameRule();

  String get name;
  String get description;

  /// Used to validate an individual word string.
  /// Return [ValidationResult.valid()] if okay.
  ValidationResult validateWord(WordScoreData word) {
    return const ValidationResult.valid();
  }

  /// Used to validate the overall board state or move configuration.
  ValidationResult validateMove(BoardModel board, Map<String, WordScoreData> words) {
    return const ValidationResult.valid();
  }

  /// Multiply or change the base score of a single word.
  int modifyWordScore(WordScoreData word, int currentScore) {
    return currentScore;
  }

  /// Multiply or change the total score of the entire turn.
  int modifyTotalScore(int totalScore) {
    return totalScore;
  }

  /// Check if the player is allowed to discard based on current discards and rules.
  bool canDiscard(int currentDiscards) {
    return true;
  }
}
