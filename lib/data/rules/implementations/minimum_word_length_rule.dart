import 'package:flamegame/data/repositories/word_repository.dart';
import 'package:flamegame/data/rules/game_rule.dart';
import 'package:flamegame/data/rules/move_resolution.dart';

class MinimumWordLengthRule extends GameRule {
  final int minLength;

  const MinimumWordLengthRule(this.minLength);

  @override
  String get name => 'Long Words Only';

  @override
  String get description => 'All words must be at least $minLength letters.';

  @override
  ValidationResult validateWord(WordScoreData word) {
    if (word.str.length < minLength) {
      return ValidationResult.invalid(
        '"${word.str}" is too short. Minimum $minLength letters.',
      );
    }
    return const ValidationResult.valid();
  }
}
