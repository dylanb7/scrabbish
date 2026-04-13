part of 'level_bloc.dart';

abstract class LevelEvent extends Equatable {
  const LevelEvent();

  @override
  List<Object?> get props => [];
}

class LevelLoadRequested extends LevelEvent {
  final String levelId;

  const LevelLoadRequested(this.levelId);

  @override
  List<Object?> get props => [levelId];
}
