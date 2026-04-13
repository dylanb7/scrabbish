import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flamegame/data/repositories/repository_interfaces.dart';
import 'package:equatable/equatable.dart';
import 'package:flamegame/data/models/board_model.dart';
import 'package:flamegame/data/models/tile_model.dart';
part 'board_event.dart';
part 'board_state.dart';

class BoardBloc extends Bloc<BoardEvent, BoardState> {
  final IBoardRepository _boardRepository;
  late final StreamSubscription<BoardModel> _repoSubscription;

  BoardBloc({required IBoardRepository boardRepository})
    : _boardRepository = boardRepository,
      super(BoardState.initial()) {
    on<BoardInitialized>(_onBoardInitialized);
    on<TilePlacedOnBoard>(_onTilePlacedOnBoard);
    on<TileRetractedFromBoard>(_onTileRetractedFromBoard);
    on<BoardMoveCommitted>(_onBoardMoveCommitted);
    on<BoardRefreshRequested>(_onBoardRefreshRequested);

    _repoSubscription = _boardRepository.changes.listen((_) {
      add(BoardRefreshRequested());
    });
  }

  @override
  Future<void> close() {
    _repoSubscription.cancel();
    return super.close();
  }

  Future<void> _onBoardInitialized(
    BoardInitialized event,
    Emitter<BoardState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    await _boardRepository.initialize(layout: event.layout);
    final board = _boardRepository.current;
    emit(
      state.copyWith(
        board: board,
        isLoading: false,
        playableArea: board.getPlayableArea(),
      ),
    );
  }

  Future<void> _onTilePlacedOnBoard(
    TilePlacedOnBoard event,
    Emitter<BoardState> emit,
  ) async {
    await _boardRepository.placeTile(event.pos, event.tile);
    final board = _boardRepository.current;
    emit(state.copyWith(board: board, playableArea: board.getPlayableArea()));
  }

  Future<void> _onTileRetractedFromBoard(
    TileRetractedFromBoard event,
    Emitter<BoardState> emit,
  ) async {
    await _boardRepository.retractTile(event.tile);
    final board = _boardRepository.current;
    emit(state.copyWith(board: board, playableArea: board.getPlayableArea()));
  }

  Future<void> _onBoardMoveCommitted(
    BoardMoveCommitted event,
    Emitter<BoardState> emit,
  ) async {
    await _boardRepository.commitMove();
    final board = _boardRepository.current;
    emit(state.copyWith(board: board, playableArea: board.getPlayableArea()));
  }

  Future<void> _onBoardRefreshRequested(
    BoardRefreshRequested event,
    Emitter<BoardState> emit,
  ) async {
    final board = _boardRepository.current;
    emit(state.copyWith(board: board, playableArea: board.getPlayableArea()));
  }
}
