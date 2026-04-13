import 'dart:async';
import 'dart:math';

import 'package:flamegame/data/models/deck_model.dart';
import 'package:flamegame/data/models/tile_model.dart';
import 'package:flamegame/data/repositories/repository_interfaces.dart';

/// Scrabble letter distribution: letter → tile count.
const Map<String, int> _kScrabbleDistribution = {
  'A': 9,
  'B': 2,
  'C': 2,
  'D': 4,
  'E': 12,
  'F': 2,
  'G': 3,
  'H': 2,
  'I': 9,
  'J': 1,
  'K': 1,
  'L': 4,
  'M': 2,
  'N': 6,
  'O': 8,
  'P': 2,
  'Q': 1,
  'R': 6,
  'S': 4,
  'T': 6,
  'U': 4,
  'V': 2,
  'W': 2,
  'X': 1,
  'Y': 2,
  'Z': 1,
};

class DeckRepository implements IDeckRepository {
  final Random _rng;
  DeckModel _deck = DeckModel.empty();
  final _controller = StreamController<DeckModel>.broadcast();

  DeckRepository({Random? random}) : _rng = random ?? Random();

  @override
  DeckModel get current => _deck;

  @override
  Stream<DeckModel> get changes => _controller.stream;

  void _emit(DeckModel deck) {
    _deck = deck;
    _controller.add(_deck);
  }

  /// Creates a freshly shuffled standard Scrabble tile deck.
  @override
  Future<void> initialize({
    Map<String, int>? distribution,
    int? letterMultPercent,
    int? wordMultPercent,
  }) async {
    final tiles = <TileData>[];
    (distribution ?? _kScrabbleDistribution).forEach((letter, count) {
      for (int i = 0; i < count; i++) {
        final det = _rng.nextInt(100);
        final isLetterMult = det < (letterMultPercent ?? 20);
        final isWordMult = !isLetterMult && det < (wordMultPercent ?? 25);

        TileMultiplier lMult = TileMultiplier.none;
        TileMultiplier wMult = TileMultiplier.none;

        if (isLetterMult) {
          lMult = _rng.nextBool() ? TileMultiplier.dl : TileMultiplier.tl;
        } else if (isWordMult) {
          wMult = _rng.nextBool() ? TileMultiplier.dw : TileMultiplier.tw;
        }

        tiles.add(
          TileData.fromLetter(
            letter,
            letterMult: lMult,
            wordMult: wMult,
          ),
        );
      }
    });

    tiles.shuffle(_rng);
    _emit(DeckModel(drawPile: tiles, discardPile: const []));
  }

  /// Draws [count] tiles from the top of the draw pile.
  /// Returns the drawn tiles.
  @override
  Future<List<TileData>> drawTiles(int count) async {
    final draw = List<TileData>.from(_deck.drawPile);
    final drawn = <TileData>[];
    for (int i = 0; i < count && draw.isNotEmpty; i++) {
      drawn.add(draw.removeAt(0));
    }
    _emit(_deck.copyWith(drawPile: draw));
    return drawn;
  }

  /// Moves [tiles] to the discard pile.
  @override
  Future<void> discard(List<TileData> tiles) async {
    _emit(_deck.copyWith(discardPile: [..._deck.discardPile, ...tiles]));
  }

  /// Shuffles the discard pile into the draw pile.
  @override
  Future<void> recycleDiscard() async {
    final recycled = List<TileData>.from(_deck.discardPile)..shuffle(_rng);
    _emit(DeckModel(
      drawPile: [..._deck.drawPile, ...recycled],
      discardPile: const [],
    ));
  }

  /// Shuffles only the draw pile in place.
  @override
  Future<void> shuffle() async {
    final draw = List<TileData>.from(_deck.drawPile)..shuffle(_rng);
    _emit(_deck.copyWith(drawPile: draw));
  }
}
