import 'package:flamegame/data/repositories/word_repository.dart';
import 'package:flamegame/data/rules/game_rule.dart';

class ConsonantBonusRule extends GameRule {
  const ConsonantBonusRule();

  static const _vowels = 'AEIOUY';

  @override
  String get name => 'Consonant Crown';

  @override
  String get description =>
      'Words with 70%+ consonants score double.';

  @override
  int modifyWordScore(WordScoreData word, int currentScore) {
    if (word.str.isEmpty) return currentScore;

    int consonants = 0;
    for (int i = 0; i < word.str.length; i++) {
      if (!_vowels.contains(word.str[i])) {
        consonants++;
      }
    }

    final ratio = consonants / word.str.length;
    if (ratio >= 0.7) {
      return currentScore * 2;
    }

    return currentScore;
  }
}
