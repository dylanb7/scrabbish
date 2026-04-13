import 'package:flamegame/data/repositories/word_repository.dart';
import 'package:flamegame/data/rules/game_rule.dart';
import 'package:flamegame/data/rules/move_resolution.dart';

class LetterBanRule extends GameRule {
  final String bannedLetters;

  const LetterBanRule(this.bannedLetters);

  @override
  String get name => 'Forbidden Letters';

  @override
  String get description =>
      'Cannot use letters: ${bannedLetters.split('').join(', ')}';

  @override
  ValidationResult validateWord(WordScoreData word) {
    for (int i = 0; i < word.str.length; i++) {
      final char = word.str[i];
      if (bannedLetters.contains(char)) {
        return ValidationResult.invalid(
          '"${word.str}" contains forbidden letter "$char".',
        );
      }
    }
    return const ValidationResult.valid();
  }
}
