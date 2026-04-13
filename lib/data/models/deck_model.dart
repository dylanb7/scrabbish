import 'package:equatable/equatable.dart';
import 'package:flamegame/data/models/tile_model.dart';

/// Immutable snapshot of the draw and discard piles.
class DeckModel extends Equatable {
  final List<TileData> drawPile;
  final List<TileData> discardPile;

  const DeckModel({
    required this.drawPile,
    required this.discardPile,
  });

  factory DeckModel.empty() => const DeckModel(
        drawPile: [],
        discardPile: [],
      );

  int get totalRemaining => drawPile.length + discardPile.length;
  bool get isDrawPileEmpty => drawPile.isEmpty;

  DeckModel copyWith({
    List<TileData>? drawPile,
    List<TileData>? discardPile,
  }) {
    return DeckModel(
      drawPile: drawPile ?? this.drawPile,
      discardPile: discardPile ?? this.discardPile,
    );
  }

  @override
  List<Object?> get props => [drawPile, discardPile];
}
