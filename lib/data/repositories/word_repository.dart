import 'dart:convert';

import 'package:built_collection/built_collection.dart';
import 'package:flamegame/data/models/tile_model.dart';
import 'package:flamegame/data/repositories/repository_interfaces.dart';
import 'package:flutter/services.dart';

class WordScoreData {
  final String str;
  final List<TileData> tiles;
  WordScoreData(this.str, this.tiles);
}

class WordRepository implements IWordRepository {
  BuiltSet<String>? _cache;

  /// Loads the word list from assets, caching it after the first call.
  Future<BuiltSet<String>> loadWordList() async {
    if (_cache != null) return _cache!;
    final re = RegExp(r'^[a-z]+$');
    final raw = await rootBundle.loadString('lib/assets/words.txt');
    _cache = const LineSplitter()
        .convert(raw)
        .toBuiltSet()
        .rebuild(
          (b) => b
            ..map((w) => w.toLowerCase().trim())
            ..where((w) => w.length > 1)
            ..where((w) => re.hasMatch(w)),
        );
    return _cache!;
  }

  /// Returns true if [word] exists in the loaded word list.
  @override
  Future<bool> isValidWord(String word) async {
    final list = await loadWordList();
    return list.contains(word.toLowerCase());
  }

  /// Detects all horizontal and vertical words formed by [newPlacements]
  /// given the full [board] state (placed + currentMove).
}
