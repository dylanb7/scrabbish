import 'package:flamegame/data/rules/game_rule.dart';

class NoDiscardsRule extends GameRule {
  const NoDiscardsRule();

  @override
  String get name => 'Tight Hand';

  @override
  String get description => 'No discards allowed.';

  @override
  bool canDiscard(int currentDiscards) {
    return false;
  }
}
