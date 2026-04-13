part of 'spelldrifter_bloc.dart';

sealed class SpelldrifterEvent extends Equatable {
  const SpelldrifterEvent();

  @override
  List<Object?> get props => [];
}

/// Start a new game session.
class GameStarted extends SpelldrifterEvent {
  const GameStarted();
}

/// Initialize gameplay based on loaded level data.
class InitializeLevel extends SpelldrifterEvent {
  final LevelModel level;
  final List<GameRule> rules;
  final List<PuzzleSlot> layout;

  const InitializeLevel({
    required this.level,
    required this.rules,
    required this.layout,
  });

  @override
  List<Object?> get props => [level, rules, layout];
}

/// Finalize the current placement on the board.
/// Board state is read directly from the repository.
class MoveSubmitted extends SpelldrifterEvent {
  const MoveSubmitted();
}

/// Notify that tiles were discarded (decrements discard counter).
class TilesWereDiscarded extends SpelldrifterEvent {
  const TilesWereDiscarded();
}

class ScoringSequenceCompleted extends SpelldrifterEvent {
  final int totalAddedScore;
  const ScoringSequenceCompleted(this.totalAddedScore);

  @override
  List<Object?> get props => [totalAddedScore];
}

class NextRoundRequested extends SpelldrifterEvent {
  const NextRoundRequested();
}

class ConsumableApplied extends SpelldrifterEvent {
  final GridPos pos;
  final ConsumableItem item;

  const ConsumableApplied(this.pos, this.item);

  @override
  List<Object?> get props => [pos, item];
}

class InventoryToggled extends SpelldrifterEvent {
  const InventoryToggled();
}

class GameResigned extends SpelldrifterEvent {
  const GameResigned();
}

class RetryFromStart extends SpelldrifterEvent {
  const RetryFromStart();
}

class LevelIntroDismissed extends SpelldrifterEvent {
  const LevelIntroDismissed();
}
