import 'package:equatable/equatable.dart';
import 'package:flamegame/data/models/board_model.dart';

sealed class ConsumableItem extends Equatable {
  final String id;
  final String name;
  final String description;
  final SlotModifier modifier;

  const ConsumableItem({
    required this.id,
    required this.name,
    required this.description,
    required this.modifier,
  });

  @override
  List<Object?> get props => [id, name, description, modifier];
}

class ModifierConsumable extends ConsumableItem {
  const ModifierConsumable({
    required super.id,
    required super.name,
    required super.description,
    required super.modifier,
  });

  static ModifierConsumable doubleWord() => const ModifierConsumable(
        id: 'cons_dw',
        name: 'Double Word',
        description: 'Apply x2 Word multiplier to a slot.',
        modifier: SlotModifier.doubleWord,
      );

  static ModifierConsumable tripleWord() => const ModifierConsumable(
        id: 'cons_tw',
        name: 'Triple Word',
        description: 'Apply x3 Word multiplier to a slot.',
        modifier: SlotModifier.tripleWord,
      );

  static ModifierConsumable doubleLetter() => const ModifierConsumable(
        id: 'cons_dl',
        name: 'Double Letter',
        description: 'Apply x2 Letter multiplier to a slot.',
        modifier: SlotModifier.doubleLetter,
      );

  static ModifierConsumable tripleLetter() => const ModifierConsumable(
        id: 'cons_tl',
        name: 'Triple Letter',
        description: 'Apply x3 Letter multiplier to a slot.',
        modifier: SlotModifier.tripleLetter,
      );
}
