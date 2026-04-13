part of 'board_bloc.dart';

sealed class BoardEvent extends Equatable {
  const BoardEvent();

  @override
  List<Object?> get props => [];
}

class BoardInitialized extends BoardEvent {
  final List<PuzzleSlot>? layout;
  const BoardInitialized({this.layout});

  @override
  List<Object?> get props => [layout];
}

class TilePlacedOnBoard extends BoardEvent {
  final GridPos pos;
  final TileData tile;
  const TilePlacedOnBoard(this.pos, this.tile);

  @override
  List<Object?> get props => [pos, tile];
}

class TileRetractedFromBoard extends BoardEvent {
  final TileData tile;
  const TileRetractedFromBoard(this.tile);

  @override
  List<Object?> get props => [tile];
}

class BoardMoveCommitted extends BoardEvent {}

/// Re-read the board state from the repository.
/// Used when another bloc (e.g. HandBloc) mutates the board repo directly.
class BoardRefreshRequested extends BoardEvent {}
