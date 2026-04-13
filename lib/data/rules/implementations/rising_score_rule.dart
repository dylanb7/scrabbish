import 'package:flamegame/data/models/board_model.dart';
import 'package:flamegame/data/repositories/word_repository.dart';
import 'package:flamegame/data/rules/game_rule.dart';
import 'package:flamegame/data/rules/move_resolution.dart';

/// Each word played in a turn must score strictly higher than the
/// player's previous best word. The "last score" is tracked in
/// SpelldrifterState.lastWordScore and passed via the move context.
class RisingScoreRule extends GameRule {
  const RisingScoreRule();

  @override
  String get name => 'Escalation';

  @override
  String get description =>
      'Each play must score higher than your last.';

  // Validation happens at the move level — we compare the total move score
  // against the previous best. Individual word validation can't access game state,
  // so this rule relies on the bloc checking lastWordScore before committing.
  //
  // For now, we mark this as always valid at the word level. The actual
  // enforcement happens in the bloc's _onMoveSubmitted via a state check.
}
