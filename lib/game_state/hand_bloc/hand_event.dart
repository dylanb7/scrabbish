part of 'hand_bloc.dart';

sealed class HandEvent extends Equatable {
  const HandEvent();

  @override
  List<Object?> get props => [];
}

class HandInitialized extends HandEvent {
  final List<TileData> initialTiles;
  const HandInitialized(this.initialTiles);

  @override
  List<Object?> get props => [initialTiles];
}

/// Draw [count] tiles from deck into hand — single event.
class HandDrawRequested extends HandEvent {
  final int count;
  const HandDrawRequested(this.count);

  @override
  List<Object?> get props => [count];
}

/// Automatically draws enough tiles to fill vacancies, recycling deck if needed.
class HandFillRequested extends HandEvent {
  const HandFillRequested();
}

/// Discard all hand tiles back to deck and redraw.
class HandDiscardRequested extends HandEvent {
  const HandDiscardRequested();
}

/// Recall tiles from the board's current move back into hand.
class HandRecallFromBoardRequested extends HandEvent {
  const HandRecallFromBoardRequested();
}

class TilesAddedToHand extends HandEvent {
  final List<TileData> tiles;
  const TilesAddedToHand(this.tiles);

  @override
  List<Object?> get props => [tiles];
}

class TileRemovedFromHand extends HandEvent {
  final TileData tile;
  const TileRemovedFromHand(this.tile);

  @override
  List<Object?> get props => [tile];
}

class HandTileSwapped extends HandEvent {
  final int oldIndex;
  final int newIndex;
  const HandTileSwapped(this.oldIndex, this.newIndex);

  @override
  List<Object?> get props => [oldIndex, newIndex];
}

class HandShuffleRequested extends HandEvent {}

// ── Selection events ──────────────────────────────────────────────────

/// Toggle a tile's selection state.
/// Normal mode: replaces existing selection (single-select).
/// Discard mode: additive toggle (multi-select).
class HandTileSelectionToggled extends HandEvent {
  final TileData tile;
  const HandTileSelectionToggled(this.tile);

  @override
  List<Object?> get props => [tile];
}

/// Clear all selections and exit discard mode.
class HandSelectionCleared extends HandEvent {
  const HandSelectionCleared();
}

/// Enter discard mode (clears any current selection first).
class HandDiscardModeEntered extends HandEvent {
  const HandDiscardModeEntered();
}

/// Exit discard mode and clear selections.
class HandDiscardModeCancelled extends HandEvent {
  const HandDiscardModeCancelled();
}

/// Discard only the currently selected tiles, draw replacements.
class HandSelectedTilesDiscarded extends HandEvent {
  const HandSelectedTilesDiscarded();
}
