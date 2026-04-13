import 'package:flamegame/data/models/board_model.dart';
import 'package:flamegame/data/repositories/word_repository.dart';
import 'package:flamegame/data/rules/game_rule.dart';
import 'package:flamegame/data/rules/move_resolution.dart';

class MinimumVowelsRule extends GameRule {
  final int minVowels;

  const MinimumVowelsRule(this.minVowels);

  @override
  String get name => 'Vowel Vow';

  @override
  String get description => 'Played words must contain at least $minVowels vowels.';

  @override
  ValidationResult validateWord(WordScoreData word) {
    int vowels = 0;
    for (int i = 0; i < word.str.length; i++) {
      if ('AEIOUY'.contains(word.str[i])) {
        vowels++;
      }
    }
    
    if (vowels < minVowels) {
      return ValidationResult.invalid(
        'Words must have at least $minVowels vowels. "${word.str}" has $vowels.',
      );
    }
    
    return const ValidationResult.valid();
  }
}
