import 'dart:async';
import 'dart:math';

import 'package:flamegame/data/models/hand_model.dart';
import 'package:flamegame/data/models/tile_model.dart';
import 'package:flamegame/data/repositories/repository_interfaces.dart';

class HandRepository implements IHandRepository {
  final Random _rng;
  HandModel _hand = HandModel.empty();
  final _controller = StreamController<HandModel>.broadcast();

  HandRepository({Random? random}) : _rng = random ?? Random();

  @override
  HandModel get current => _hand;

  @override
  Stream<HandModel> get changes => _controller.stream;

  void _emit(HandModel hand) {
    _hand = hand;
    _controller.add(_hand);
  }

  /// Returns a new [HandModel] containing [tiles], capped at [capacity].
  @override
  Future<void> deal(List<TileData> tiles, {int capacity = 7}) async {
    _emit(HandModel(tiles: tiles.take(capacity).toList(), capacity: capacity));
  }

  /// Swaps the tile at [from] to position [to].
  @override
  Future<void> reorder(int from, int to) async {
    if (from < 0 ||
        from >= _hand.tiles.length ||
        to < 0 ||
        to >= _hand.tiles.length) {
      return;
    }
    final tiles = List<TileData>.from(_hand.tiles);
    final tile = tiles.removeAt(from);
    tiles.insert(to, tile);
    _emit(_hand.copyWith(tiles: tiles));
  }

  /// Shuffles the hand in place.
  @override
  Future<void> shuffle() async {
    final tiles = List<TileData>.from(_hand.tiles)..shuffle(_rng);
    _emit(_hand.copyWith(tiles: tiles));
  }

  /// Adds multiple [tiles] to the hand.
  @override
  Future<void> addTiles(List<TileData> tiles) async {
    _emit(_hand.copyWith(tiles: [..._hand.tiles, ...tiles]));
  }

  /// Removes [tile] from the hand by id.
  @override
  Future<void> removeTile(TileData tile) async {
    final tiles = List<TileData>.from(_hand.tiles)
      ..removeWhere((t) => t.id == tile.id);
    _emit(_hand.copyWith(tiles: tiles));
  }

  /// Clear all tiles and return them.
  @override
  Future<List<TileData>> clear() async {
    final tiles = List<TileData>.from(_hand.tiles);
    _emit(_hand.copyWith(tiles: const []));
    return tiles;
  }
}
