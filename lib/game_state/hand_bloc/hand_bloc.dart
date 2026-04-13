import 'package:flamegame/data/models/hand_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flamegame/data/repositories/repository_interfaces.dart';
import 'package:equatable/equatable.dart';
import 'package:flamegame/data/models/tile_model.dart';
part 'hand_event.dart';
part 'hand_state.dart';

class HandBloc extends Bloc<HandEvent, HandState> {
  final IHandRepository _handRepository;
  final IDeckRepository _deckRepository;
  final IBoardRepository _boardRepository;

  HandBloc({
    required IHandRepository handRepository,
    required IDeckRepository deckRepository,
    required IBoardRepository boardRepository,
  })  : _handRepository = handRepository,
        _deckRepository = deckRepository,
        _boardRepository = boardRepository,
        super(HandState.initial()) {
    on<HandInitialized>(_onHandInitialized);
    on<HandDrawRequested>(_onHandDrawRequested);
    on<HandFillRequested>(_onHandFillRequested);
    on<HandDiscardRequested>(_onHandDiscardRequested);
    on<HandRecallFromBoardRequested>(_onHandRecallFromBoardRequested);
    on<TilesAddedToHand>(_onTilesAddedToHand);
    on<TileRemovedFromHand>(_onTileRemovedFromHand);
    on<HandTileSwapped>(_onHandTileSwapped);
    on<HandShuffleRequested>(_onHandShuffleRequested);
    // Selection events
    on<HandTileSelectionToggled>(_onTileSelectionToggled);
    on<HandSelectionCleared>(_onSelectionCleared);
    on<HandDiscardModeEntered>(_onDiscardModeEntered);
    on<HandDiscardModeCancelled>(_onDiscardModeCancelled);
    on<HandSelectedTilesDiscarded>(_onSelectedTilesDiscarded);
  }

  Future<void> _onHandInitialized(
    HandInitialized event,
    Emitter<HandState> emit,
  ) async {
    await _handRepository.deal(event.initialTiles);
    emit(state.copyWith(hand: _handRepository.current));
  }

  /// Draw tiles from deck directly into hand — single event replaces
  /// the old 2-bloc coordination dance.
  Future<void> _onHandDrawRequested(
    HandDrawRequested event,
    Emitter<HandState> emit,
  ) async {
    final drawn = await _deckRepository.drawTiles(event.count);
    await _handRepository.addTiles(drawn);
    emit(state.copyWith(hand: _handRepository.current));
  }

  Future<void> _onHandFillRequested(
    HandFillRequested event,
    Emitter<HandState> emit,
  ) async {
    final vacancies = _handRepository.current.vacancies;
    if (vacancies <= 0) return;

    if (_deckRepository.current.drawPile.length < vacancies) {
      await _deckRepository.recycleDiscard();
    }

    final drawn = await _deckRepository.drawTiles(vacancies);
    await _handRepository.addTiles(drawn);
    emit(state.copyWith(hand: _handRepository.current));
  }

  /// Discard all tiles in hand back to the deck discard pile,
  /// then draw fresh tiles.
  Future<void> _onHandDiscardRequested(
    HandDiscardRequested event,
    Emitter<HandState> emit,
  ) async {
    final discarded = await _handRepository.clear();
    await _deckRepository.discard(discarded);

    // Auto-recycle if draw pile is too small
    final vacancies = _handRepository.current.capacity;
    if (_deckRepository.current.drawPile.length < vacancies) {
      await _deckRepository.recycleDiscard();
    }

    final drawn = await _deckRepository.drawTiles(vacancies);
    await _handRepository.addTiles(drawn);
    emit(state.copyWith(
      hand: _handRepository.current,
      selectedTileIds: {},
      isDiscardMode: false,
    ));
  }

  /// Recall tiles from the board's current move back into hand.
  Future<void> _onHandRecallFromBoardRequested(
    HandRecallFromBoardRequested event,
    Emitter<HandState> emit,
  ) async {
    final recalled = await _boardRepository.recallMove();
    await _handRepository.addTiles(recalled);
    emit(state.copyWith(hand: _handRepository.current));
  }

  Future<void> _onTilesAddedToHand(
    TilesAddedToHand event,
    Emitter<HandState> emit,
  ) async {
    await _handRepository.addTiles(event.tiles);
    emit(state.copyWith(hand: _handRepository.current));
  }

  Future<void> _onTileRemovedFromHand(
    TileRemovedFromHand event,
    Emitter<HandState> emit,
  ) async {
    await _handRepository.removeTile(event.tile);
    emit(state.copyWith(hand: _handRepository.current));
  }

  Future<void> _onHandTileSwapped(
    HandTileSwapped event,
    Emitter<HandState> emit,
  ) async {
    await _handRepository.reorder(event.oldIndex, event.newIndex);
    emit(state.copyWith(hand: _handRepository.current));
  }

  Future<void> _onHandShuffleRequested(
    HandShuffleRequested event,
    Emitter<HandState> emit,
  ) async {
    await _handRepository.shuffle();
    emit(state.copyWith(hand: _handRepository.current));
  }

  // ── Selection handlers ────────────────────────────────────────────

  void _onTileSelectionToggled(
    HandTileSelectionToggled event,
    Emitter<HandState> emit,
  ) {
    final tileId = event.tile.id;

    if (state.isDiscardMode) {
      // Multi-select toggle: add/remove from set
      final updated = Set<String>.from(state.selectedTileIds);
      if (updated.contains(tileId)) {
        updated.remove(tileId);
      } else {
        updated.add(tileId);
      }
      emit(state.copyWith(selectedTileIds: updated));
    } else {
      // Single-select replacement: if already selected → deselect, else replace
      if (state.selectedTileIds.contains(tileId)) {
        emit(state.copyWith(selectedTileIds: {}));
      } else {
        emit(state.copyWith(selectedTileIds: {tileId}));
      }
    }
  }

  void _onSelectionCleared(
    HandSelectionCleared event,
    Emitter<HandState> emit,
  ) {
    emit(state.copyWith(selectedTileIds: {}, isDiscardMode: false));
  }

  void _onDiscardModeEntered(
    HandDiscardModeEntered event,
    Emitter<HandState> emit,
  ) {
    emit(state.copyWith(isDiscardMode: true, selectedTileIds: {}));
  }

  void _onDiscardModeCancelled(
    HandDiscardModeCancelled event,
    Emitter<HandState> emit,
  ) {
    emit(state.copyWith(isDiscardMode: false, selectedTileIds: {}));
  }

  /// Discard only the selected tiles, draw replacements, exit discard mode.
  Future<void> _onSelectedTilesDiscarded(
    HandSelectedTilesDiscarded event,
    Emitter<HandState> emit,
  ) async {
    final tilesToDiscard = state.selectedTiles;
    if (tilesToDiscard.isEmpty) return;

    // Remove each selected tile from the hand
    for (final tile in tilesToDiscard) {
      await _handRepository.removeTile(tile);
    }
    await _deckRepository.discard(tilesToDiscard);

    // Auto-recycle if draw pile is too small
    final vacancies = _handRepository.current.vacancies;
    if (_deckRepository.current.drawPile.length < vacancies) {
      await _deckRepository.recycleDiscard();
    }

    // Draw replacements to fill vacancies
    final drawn = await _deckRepository.drawTiles(vacancies);
    await _handRepository.addTiles(drawn);

    emit(state.copyWith(
      hand: _handRepository.current,
      selectedTileIds: {},
      isDiscardMode: false,
    ));
  }
}
