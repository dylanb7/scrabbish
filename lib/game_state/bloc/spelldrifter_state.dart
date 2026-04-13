part of 'spelldrifter_bloc.dart';

enum GameStatus { playing, won, scoring, levelComplete, gameOver, levelIntro }

class SpelldrifterState extends Equatable {
  final GameStatus status;
  final int score;
  final int targetScore;
  final int discardsRemaining;
  final int maxDiscards;
  final String currentLevelId;

  // Animation triggers
  final int invalidMoveTrigger;
  final List<GridPos> errorTiles;
  final List<ScoredWord> scoringQueue;
  final List<List<ScoredWord>> playedWords;
  final List<ConsumableItem> inventory;
  final bool showingInventory;
  final int lastWordScore;

  const SpelldrifterState({
    required this.status,
    required this.score,
    required this.targetScore,
    required this.discardsRemaining,
    required this.maxDiscards,
    required this.currentLevelId,
    this.invalidMoveTrigger = 0,
    this.errorTiles = const [],
    this.scoringQueue = const [],
    this.playedWords = const [],
    this.inventory = const [],
    this.showingInventory = false,
    this.lastWordScore = 0,
  });

  factory SpelldrifterState.initial() => const SpelldrifterState(
    status: GameStatus.playing,
    score: 0,
    targetScore: 100,
    discardsRemaining: 3,
    maxDiscards: 3,
    currentLevelId: 'level_1',
  );

  SpelldrifterState copyWith({
    GameStatus? status,
    int? score,
    int? targetScore,
    int? discardsRemaining,
    int? maxDiscards,
    int? invalidMoveTrigger,
    List<GridPos>? errorTiles,
    List<ScoredWord>? scoringQueue,
    List<List<ScoredWord>>? playedWords,
    List<ConsumableItem>? inventory,
    bool? showingInventory,
    String? currentLevelId,
    int? lastWordScore,
  }) {
    return SpelldrifterState(
      status: status ?? this.status,
      score: score ?? this.score,
      targetScore: targetScore ?? this.targetScore,
      discardsRemaining: discardsRemaining ?? this.discardsRemaining,
      maxDiscards: maxDiscards ?? this.maxDiscards,
      currentLevelId: currentLevelId ?? this.currentLevelId,
      invalidMoveTrigger: invalidMoveTrigger ?? this.invalidMoveTrigger,
      errorTiles: errorTiles ?? this.errorTiles,
      scoringQueue: scoringQueue ?? this.scoringQueue,
      playedWords: playedWords ?? this.playedWords,
      inventory: inventory ?? this.inventory,
      showingInventory: showingInventory ?? this.showingInventory,
      lastWordScore: lastWordScore ?? this.lastWordScore,
    );
  }

  @override
  List<Object?> get props => [
        status,
        score,
        targetScore,
        discardsRemaining,
        maxDiscards,
        invalidMoveTrigger,
        errorTiles,
        scoringQueue,
        playedWords,
        currentLevelId,
        inventory,
        showingInventory,
        lastWordScore,
      ];
}

class RuleDescription extends Equatable {
  final String name;
  final String description;

  const RuleDescription({required this.name, required this.description});

  @override
  List<Object?> get props => [name, description];
}
