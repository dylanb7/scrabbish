import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:flamegame/data/models/board_model.dart';
import 'package:flamegame/data/models/level_model.dart';
import 'package:flamegame/data/rules/game_rule.dart';
import 'package:flamegame/data/repositories/repository_interfaces.dart';
import 'package:flamegame/game_state/bloc/spelldrifter_bloc.dart';

part 'level_event.dart';
part 'level_state.dart';

class LevelBloc extends Bloc<LevelEvent, LevelState> {
  final ILevelRepository _levelRepository;

  LevelBloc({required ILevelRepository levelRepository})
    : _levelRepository = levelRepository,
      super(LevelState.initial()) {
    on<LevelLoadRequested>(_onLevelLoadRequested);
  }

  Future<void> _onLevelLoadRequested(
    LevelLoadRequested event,
    Emitter<LevelState> emit,
  ) async {
    emit(state.copyWith(status: LevelStatus.loading));
    try {
      final level = await _levelRepository.loadLevel(event.levelId);
      final rules = _levelRepository.parseRules(level.rules);
      final layout = _levelRepository.generateSlots(level);

      final ruleDescriptions = rules
          .map((r) => RuleDescription(name: r.name, description: r.description))
          .toList();

      emit(
        state.copyWith(
          status: LevelStatus.loaded,
          level: level,
          rules: rules,
          layout: layout,
          activeRuleDescriptions: ruleDescriptions,
        ),
      );
    } catch (e) {
      emit(state.copyWith(status: LevelStatus.error, error: e.toString()));
    }
  }
}
