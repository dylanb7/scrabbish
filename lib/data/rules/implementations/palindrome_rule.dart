import 'package:flamegame/data/models/board_model.dart';
import 'package:flamegame/data/repositories/word_repository.dart';
import 'package:flamegame/data/rules/game_rule.dart';

class PalindromeRule extends GameRule {
  @override
  String get name => 'Ouroboros';

  @override
  String get description => 'Palindrome scores are squared.';

  @override
  int modifyWordScore(WordScoreData word, int currentScore) {
    if (word.str.length <= 1) return currentScore;
    
    // Check if palindrome
    final reversed = word.str.split('').reversed.join('');
    if (word.str == reversed) {
      return currentScore * currentScore;
    }
    
    return currentScore;
  }
}
