import 'package:equatable/equatable.dart';
import 'package:flamegame/data/models/tile_model.dart';

/// Immutable snapshot of the player's hand.
class HandModel extends Equatable {
  final List<TileData> tiles;
  final int capacity;

  const HandModel({
    required this.tiles,
    this.capacity = 7,
  });

  factory HandModel.empty({int capacity = 7}) =>
      HandModel(tiles: const [], capacity: capacity);

  bool get isFull => tiles.length >= capacity;
  bool get isEmpty => tiles.isEmpty;
  int get count => tiles.length;
  int get vacancies => capacity - tiles.length;

  HandModel copyWith({List<TileData>? tiles, int? capacity}) {
    return HandModel(
      tiles: tiles ?? this.tiles,
      capacity: capacity ?? this.capacity,
    );
  }

  @override
  List<Object?> get props => [tiles, capacity];
}
