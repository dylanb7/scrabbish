import 'package:equatable/equatable.dart';
import 'package:flamegame/data/models/board_model.dart';
import 'package:flamegame/data/repositories/word_repository.dart';

/// The multiplier result returned by resolving a slot or tile modifier.
class ModifierResolution extends Equatable {
  final int letterMultiplier;
  final int wordMultiplier;

  const ModifierResolution({
    this.letterMultiplier = 1,
    this.wordMultiplier = 1,
  });

  @override
  List<Object?> get props => [letterMultiplier, wordMultiplier];
}

/// Data class to indicate whether a rule passes or fails.
class ValidationResult extends Equatable {
  final bool isValid;
  final String? errorMessage;
  final List<GridPos> errorTiles;

  const ValidationResult.valid()
      : isValid = true,
        errorMessage = null,
        errorTiles = const [];

  const ValidationResult.invalid(this.errorMessage, {this.errorTiles = const []})
      : isValid = false;

  @override
  List<Object?> get props => [isValid, errorMessage, errorTiles];
}

/// A word that has been evaluated and scored by the rules engine.
class ScoredWord extends Equatable {
  final WordScoreData wordData;
  final int score;
  final List<String> appliedRules;

  const ScoredWord({
    required this.wordData,
    required this.score,
    this.appliedRules = const [],
  });

  @override
  List<Object?> get props => [wordData, score, appliedRules];
}

/// The final result of a move being processed by the rules engine.
class MoveResolution extends Equatable {
  final bool isValid;
  final List<GridPos> errorTiles;
  final String? errorMessage;
  final List<ScoredWord> scoredWords;
  final int totalScore;

  const MoveResolution({
    required this.isValid,
    required this.errorTiles,
    this.errorMessage,
    required this.scoredWords,
    required this.totalScore,
  });

  factory MoveResolution.invalid(ValidationResult error) {
    return MoveResolution(
      isValid: false,
      errorTiles: error.errorTiles,
      errorMessage: error.errorMessage,
      scoredWords: const [],
      totalScore: 0,
    );
  }

  @override
  List<Object?> get props => [isValid, errorTiles, errorMessage, scoredWords, totalScore];
}
