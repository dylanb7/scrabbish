import 'package:equatable/equatable.dart';

class LevelModel extends Equatable {
  final String name;
  final String description;
  final int targetScore;
  final int maxDiscards;
  final bool isBoss;
  final int boardWidth;
  final int boardHeight;
  final List<String> rules;
  final Map<String, String> slots;

  const LevelModel({
    required this.name,
    required this.description,
    required this.targetScore,
    required this.maxDiscards,
    required this.isBoss,
    required this.boardWidth,
    required this.boardHeight,
    required this.rules,
    required this.slots,
  });

  @override
  List<Object?> get props => [
    name,
    description,
    targetScore,
    maxDiscards,
    isBoss,
    boardWidth,
    boardHeight,
    rules,
    slots,
  ];
}
