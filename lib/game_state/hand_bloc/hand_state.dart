part of 'hand_bloc.dart';

class HandState extends Equatable {
  final HandModel hand;
  final bool isLoading;
  final Set<String> selectedTileIds;
  final bool isDiscardMode;

  const HandState({
    required this.hand,
    this.isLoading = false,
    this.selectedTileIds = const {},
    this.isDiscardMode = false,
  });

  factory HandState.initial() => HandState(hand: HandModel.empty());

  /// Returns the single selected tile when in normal mode (not discard mode)
  /// and exactly one tile is selected. Used for tap-to-place.
  TileData? get singleSelectedTile {
    if (isDiscardMode) return null;
    if (selectedTileIds.length != 1) return null;
    final id = selectedTileIds.first;
    return hand.tiles.cast<TileData?>().firstWhere(
          (t) => t!.id == id,
          orElse: () => null,
        );
  }

  /// Returns the list of selected TileData objects. Used for discard confirm.
  List<TileData> get selectedTiles =>
      hand.tiles.where((t) => selectedTileIds.contains(t.id)).toList();

  HandState copyWith({
    HandModel? hand,
    bool? isLoading,
    Set<String>? selectedTileIds,
    bool? isDiscardMode,
  }) {
    return HandState(
      hand: hand ?? this.hand,
      isLoading: isLoading ?? this.isLoading,
      selectedTileIds: selectedTileIds ?? this.selectedTileIds,
      isDiscardMode: isDiscardMode ?? this.isDiscardMode,
    );
  }

  @override
  List<Object?> get props => [hand, isLoading, selectedTileIds, isDiscardMode];
}
