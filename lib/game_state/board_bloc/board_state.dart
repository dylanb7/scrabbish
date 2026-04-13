part of 'board_bloc.dart';

class BoardState extends Equatable {
  final BoardModel board;
  final bool isLoading;
  final Set<GridPos> playableArea;

  const BoardState({
    required this.board,
    this.isLoading = false,
    required this.playableArea,
  });

  factory BoardState.initial() =>
      BoardState(board: BoardModel.empty(), playableArea: {});

  BoardState copyWith({
    BoardModel? board,
    bool? isLoading,
    Set<GridPos>? playableArea,
  }) {
    return BoardState(
      board: board ?? this.board,
      isLoading: isLoading ?? this.isLoading,
      playableArea: playableArea ?? this.playableArea,
    );
  }

  @override
  List<Object?> get props => [board, isLoading, playableArea];
}
