import 'package:equatable/equatable.dart';
import 'package:uuid/uuid.dart';
import 'package:flamegame/data/repositories/word_repository.dart';
import 'package:flamegame/data/rules/move_resolution.dart';

sealed class TileMultiplier extends Equatable {
  final String label;
  final int value;

  const TileMultiplier(this.label, {this.value = 1});

  ModifierResolution resolve(WordScoreData word, TileData tile);

  @override
  List<Object?> get props => [label, value];

  static const none = NoTileMultiplier();
  static const dl = DoubleLetterTile();
  static const tl = TripleLetterTile();
  static const dw = DoubleWordTile();
  static const tw = TripleWordTile();
}

class NoTileMultiplier extends TileMultiplier {
  const NoTileMultiplier() : super('None');
  @override
  ModifierResolution resolve(WordScoreData word, TileData tile) => const ModifierResolution();
}

class DoubleLetterTile extends TileMultiplier {
  const DoubleLetterTile() : super('DL', value: 2);
  @override
  ModifierResolution resolve(WordScoreData word, TileData tile) => const ModifierResolution(letterMultiplier: 2);
}

class TripleLetterTile extends TileMultiplier {
  const TripleLetterTile() : super('TL', value: 3);
  @override
  ModifierResolution resolve(WordScoreData word, TileData tile) => const ModifierResolution(letterMultiplier: 3);
}

class DoubleWordTile extends TileMultiplier {
  const DoubleWordTile() : super('DW', value: 2);
  @override
  ModifierResolution resolve(WordScoreData word, TileData tile) => const ModifierResolution(wordMultiplier: 2);
}

class TripleWordTile extends TileMultiplier {
  const TripleWordTile() : super('TW', value: 3);
  @override
  ModifierResolution resolve(WordScoreData word, TileData tile) => const ModifierResolution(wordMultiplier: 3);
}

class TileData extends Equatable {
  final String id;
  final String letter;
  final int basePoints;
  final TileMultiplier letterMult;
  final TileMultiplier wordMult;

  TileData({
    String? id,
    required this.letter,
    required this.basePoints,
    this.letterMult = TileMultiplier.none,
    this.wordMult = TileMultiplier.none,
  }) : id = id ?? const Uuid().v4();

  int get scoreValue => basePoints * letterMult.value;

  factory TileData.fromLetter(
    String letter, {
    TileMultiplier letterMult = TileMultiplier.none,
    TileMultiplier wordMult = TileMultiplier.none,
  }) {
    return TileData(
      letter: letter.toUpperCase(),
      basePoints: scrabblePoints(letter),
      letterMult: letterMult,
      wordMult: wordMult,
    );
  }

  static int scrabblePoints(String letter) {
    final l = letter.toUpperCase();
    if ('AEIOULNSTR'.contains(l)) return 1;
    if ('DG'.contains(l)) return 2;
    if ('BCMP'.contains(l)) return 3;
    if ('FHVWY'.contains(l)) return 4;
    if ('K'.contains(l)) return 5;
    if ('JX'.contains(l)) return 8;
    if ('QZ'.contains(l)) return 10;
    return 0;
  }

  @override
  List<Object?> get props => [id, letter, basePoints, letterMult, wordMult];

  TileData copyWith({
    TileMultiplier? letterMult,
    TileMultiplier? wordMult,
  }) {
    return TileData(
      id: id,
      letter: letter,
      basePoints: basePoints,
      letterMult: letterMult ?? this.letterMult,
      wordMult: wordMult ?? this.wordMult,
    );
  }
}
