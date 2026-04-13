part of 'level_bloc.dart';

enum LevelStatus { initial, loading, loaded, error }

class LevelState extends Equatable {
  final LevelStatus status;
  final LevelModel? level;
  final String? error;
  final List<RuleDescription> activeRuleDescriptions;
  final List<GameRule> rules;
  final List<PuzzleSlot> layout;

  const LevelState({
    required this.status,
    this.level,
    this.error,
    this.activeRuleDescriptions = const [],
    this.rules = const [],
    this.layout = const [],
  });

  factory LevelState.initial() => const LevelState(
        status: LevelStatus.initial,
      );

  LevelState copyWith({
    LevelStatus? status,
    LevelModel? level,
    String? error,
    List<RuleDescription>? activeRuleDescriptions,
    List<GameRule>? rules,
    List<PuzzleSlot>? layout,
  }) {
    return LevelState(
      status: status ?? this.status,
      level: level ?? this.level,
      error: error ?? this.error,
      activeRuleDescriptions:
          activeRuleDescriptions ?? this.activeRuleDescriptions,
      rules: rules ?? this.rules,
      layout: layout ?? this.layout,
    );
  }

  @override
  List<Object?> get props =>
      [status, level, error, activeRuleDescriptions, rules, layout];
}
