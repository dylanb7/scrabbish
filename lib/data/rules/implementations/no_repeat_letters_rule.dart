import 'package:flamegame/data/repositories/word_repository.dart';
import 'package:flamegame/data/rules/game_rule.dart';
import 'package:flamegame/data/rules/move_resolution.dart';

class NoRepeatLettersRule extends GameRule {
  const NoRepeatLettersRule();

  @override
  String get name => 'Unique';

  @override
  String get description => 'Words cannot contain repeated letters.';

  @override
  ValidationResult validateWord(WordScoreData word) {
    final seen = <String>{};
    for (int i = 0; i < word.str.length; i++) {
      final char = word.str[i];
      if (seen.contains(char)) {
        return ValidationResult.invalid(
          '"${word.str}" has repeated letter "$char".',
        );
      }
      seen.add(char);
    }
    return const ValidationResult.valid();
  }
}
