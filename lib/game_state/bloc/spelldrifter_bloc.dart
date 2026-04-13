import 'package:bloc/bloc.dart';
import 'package:flamegame/data/repositories/repository_interfaces.dart';
import 'package:equatable/equatable.dart';
import 'package:flamegame/data/models/board_model.dart';
import 'package:flamegame/data/rules/game_rule.dart';
import 'package:flamegame/data/rules/move_resolution.dart';

import 'package:flamegame/data/models/consumable_model.dart';
import 'package:flamegame/data/models/level_model.dart';

part 'spelldrifter_event.dart';
part 'spelldrifter_state.dart';

class SpelldrifterBloc extends Bloc<SpelldrifterEvent, SpelldrifterState> {
  final IBoardRepository _boardRepository;
  final IRulesRepository _rulesRepository;
  final IDeckRepository _deckRepository;
  final IHandRepository _handRepository;

  SpelldrifterBloc({
    required IBoardRepository boardRepository,
    required IRulesRepository rulesRepository,
    required IDeckRepository deckRepository,
    required IHandRepository handRepository,
  }) : _boardRepository = boardRepository,
       _rulesRepository = rulesRepository,
       _deckRepository = deckRepository,
       _handRepository = handRepository,
       super(SpelldrifterState.initial()) {
    on<GameStarted>(_onGameStarted);
    on<InitializeLevel>(_onInitializeLevel);
    on<MoveSubmitted>(_onMoveSubmitted);
    on<ScoringSequenceCompleted>(_onScoringSequenceCompleted);
    on<TilesWereDiscarded>(_onTilesDiscarded);
    on<NextRoundRequested>(_onNextRoundRequested);
    on<ConsumableApplied>(_onConsumableApplied);
    on<InventoryToggled>(_onInventoryToggled);
    on<GameResigned>(_onGameResigned);
    on<RetryFromStart>(_onRetryFromStart);
    on<LevelIntroDismissed>(_onLevelIntroDismissed);
  }

  Future<void> _onGameStarted(
    GameStarted event,
    Emitter<SpelldrifterState> emit,
  ) async {
    // GameStarted now just signals the intent to start/restart.
    // The actual level initialization will happen via InitializeLevel
    // after LevelBloc loads the data.
  }

  Future<void> _onInitializeLevel(
    InitializeLevel event,
    Emitter<SpelldrifterState> emit,
  ) async {
    final level = event.level;
    _rulesRepository.setRules(event.rules);

    await _boardRepository.initialize(layout: event.layout);

    emit(
      state.copyWith(
        status: GameStatus.levelIntro,
        targetScore: level.targetScore,
        discardsRemaining: level.maxDiscards,
        maxDiscards: level.maxDiscards,
        lastWordScore: 0,
        inventory: [
          ModifierConsumable.doubleWord(),
          ModifierConsumable.tripleLetter(),
          ModifierConsumable.doubleLetter(),
        ],
      ),
    );
  }

  void _onLevelIntroDismissed(
    LevelIntroDismissed event,
    Emitter<SpelldrifterState> emit,
  ) {
    emit(state.copyWith(status: GameStatus.playing));
  }

  Future<void> _onMoveSubmitted(
    MoveSubmitted event,
    Emitter<SpelldrifterState> emit,
  ) async {
    // Read board state directly from the repository
    final board = _boardRepository.current;
    if (board.currentMove.isEmpty) return;

    final formedWords = await board.detectWords(
      board.currentMove.keys.toList(),
    );

    if (formedWords.isEmpty) return;

    // Resolve move using rule engine
    final resolution = await _rulesRepository.resolveMove(board, formedWords);

    if (!resolution.isValid) {
      final tilesToShake = resolution.errorTiles.isNotEmpty
          ? resolution.errorTiles
          : board.currentMove.keys.toList();

      emit(
        state.copyWith(
          invalidMoveTrigger: state.invalidMoveTrigger + 1,
          errorTiles: tilesToShake,
        ),
      );
      return;
    }

    // Rising score rule: check if this move outscores the last
    final hasRisingRule = _rulesRepository.activeRules
        .any((r) => r.name == 'Escalation');
    if (hasRisingRule && state.lastWordScore > 0) {
      final moveTotal = resolution.scoredWords.fold(0, (sum, w) => sum + w.score);
      if (moveTotal <= state.lastWordScore) {
        emit(
          state.copyWith(
            invalidMoveTrigger: state.invalidMoveTrigger + 1,
            errorTiles: board.currentMove.keys.toList(),
          ),
        );
        return;
      }
    }

    emit(
      state.copyWith(
        status: GameStatus.scoring,
        scoringQueue: resolution.scoredWords,
      ),
    );
  }

  Future<void> _onScoringSequenceCompleted(
    ScoringSequenceCompleted event,
    Emitter<SpelldrifterState> emit,
  ) async {
    await _boardRepository.commitMove();

    final newScore = state.score + event.totalAddedScore;
    final isLevelComplete = newScore >= state.targetScore;

    // Track the highest individual word score from this move for rising_score rule
    int highestWordScore = state.lastWordScore;
    for (final sw in state.scoringQueue) {
      if (sw.score > highestWordScore) {
        highestWordScore = sw.score;
      }
    }

    emit(
      state.copyWith(
        status: isLevelComplete ? GameStatus.levelComplete : GameStatus.playing,
        score: newScore,
        playedWords: [...state.playedWords, List.from(state.scoringQueue)],
        scoringQueue: const [],
        lastWordScore: highestWordScore,
      ),
    );
  }

  void _onTilesDiscarded(
    TilesWereDiscarded event,
    Emitter<SpelldrifterState> emit,
  ) {
    if (state.discardsRemaining <= 0) return;
    if (!_rulesRepository.canDiscard(state.discardsRemaining)) return;

    emit(state.copyWith(discardsRemaining: state.discardsRemaining - 1));
  }

  Future<void> _onNextRoundRequested(
    NextRoundRequested event,
    Emitter<SpelldrifterState> emit,
  ) async {
    // Reset core repositories for next round
    await _deckRepository.initialize();
    await _handRepository.clear();
    await _boardRepository.initialize(layout: const []); // Clear current board state

    // Determine next level
    final currentLevelNum = int.tryParse(state.currentLevelId.split('_').last) ?? 1;
    final nextLevelNum = currentLevelNum + 1;

    // Cap at 5 for now
    if (nextLevelNum > 5) {
      // Loop back to level 1 for now, or could show "Victory"
      add(const GameStarted());
      return;
    }

    final nextLevelId = 'level_$nextLevelNum';

    // Update state to next level and reset status
    emit(
      state.copyWith(
        currentLevelId: nextLevelId,
        status: GameStatus.playing,
        score: 0,
        playedWords: const [],
        lastWordScore: 0,
      ),
    );

    // Initial load will be triggered by LevelBloc listener in UI or main.dart
  }

  Future<void> _onConsumableApplied(
    ConsumableApplied event,
    Emitter<SpelldrifterState> emit,
  ) async {
    // 1. Permanently update the board
    await _boardRepository.updateSlotModifier(event.pos, event.item.modifier);

    // 2. Remove the item from inventory
    final newInventory = List<ConsumableItem>.from(state.inventory);
    newInventory.removeWhere((item) => item.id == event.item.id);

    emit(state.copyWith(inventory: newInventory));
  }

  void _onInventoryToggled(
    InventoryToggled event,
    Emitter<SpelldrifterState> emit,
  ) {
    emit(state.copyWith(showingInventory: !state.showingInventory));
  }

  void _onGameResigned(
    GameResigned event,
    Emitter<SpelldrifterState> emit,
  ) {
    emit(state.copyWith(status: GameStatus.gameOver));
  }

  Future<void> _onRetryFromStart(
    RetryFromStart event,
    Emitter<SpelldrifterState> emit,
  ) async {
    // Reset everything back to level 1
    await _deckRepository.initialize();
    await _handRepository.clear();
    await _boardRepository.initialize(layout: const []);

    emit(
      SpelldrifterState.initial(),
    );

    add(const GameStarted());
  }
}
