import 'package:flutter/services.dart' show rootBundle;
import 'package:yaml/yaml.dart';
import 'package:flamegame/data/models/level_model.dart';
import 'package:flamegame/data/models/board_model.dart';
import 'package:flamegame/data/rules/game_rule.dart';
import 'package:flamegame/data/rules/implementations/minimum_vowels_rule.dart';
import 'package:flamegame/data/rules/implementations/no_discards_rule.dart';
import 'package:flamegame/data/rules/implementations/palindrome_rule.dart';
import 'package:flamegame/data/rules/implementations/minimum_word_length_rule.dart';
import 'package:flamegame/data/rules/implementations/consonants_only_bonus_rule.dart';
import 'package:flamegame/data/rules/implementations/no_repeat_letters_rule.dart';
import 'package:flamegame/data/rules/implementations/rising_score_rule.dart';
import 'package:flamegame/data/rules/implementations/letter_ban_rule.dart';

import 'package:flamegame/data/repositories/repository_interfaces.dart';

class LevelRepository implements ILevelRepository {
  @override
  Future<LevelModel> loadLevel(String levelId) async {
    final path = 'assets/levels/$levelId.yaml';
    try {
      final yamlString = await rootBundle.loadString(path);
      final doc = loadYaml(yamlString);

      print('--- Level Repository: Loading $levelId ---');
      print('Target Score: ${doc['target_score']}');

      // Parse mapping
      final rulesList =
          (doc['rules'] as YamlList?)?.map((e) => e.toString()).toList() ?? [];

      final slotsMap = <String, String>{};
      if (doc['slots'] is YamlMap) {
        for (final key in (doc['slots'] as YamlMap).keys) {
          slotsMap[key.toString()] = doc['slots'][key].toString();
        }
      }

      return LevelModel(
        name: doc['name'] ?? 'Unknown Level',
        description: doc['description'] ?? '',
        targetScore: doc['target_score'] ?? 100,
        maxDiscards: doc['max_discards'] ?? 3,
        isBoss: doc['is_boss'] ?? false,
        boardWidth: doc['board_width'] ?? 5,
        boardHeight: doc['board_height'] ?? 5,
        rules: rulesList,
        slots: slotsMap,
      );
    } catch (e) {
      print('--- Level Repository ERROR ---');
      print('Failed to load level $levelId at $path');
      print('Error: $e');
      rethrow;
    }
  }

  @override
  List<PuzzleSlot> generateSlots(LevelModel level) {
    final halfWidth = level.boardWidth ~/ 2;
    final halfHeight = level.boardHeight ~/ 2;
    final slots = <PuzzleSlot>[];
    
    for (int y = -halfHeight; y <= halfHeight; y++) {
      for (int x = -halfWidth; x <= halfWidth; x++) {
        final key = '$x,$y';
        final isStart = x == 0 && y == 0;
        
        bool isBlocked = false;
        SlotModifier modifier = SlotModifier.none;
        
        if (level.slots.containsKey(key)) {
          final type = level.slots[key]!;
          if (type == 'blocked') isBlocked = true;
          else if (type == 'dl') modifier = SlotModifier.doubleLetter;
          else if (type == 'tl') modifier = SlotModifier.tripleLetter;
          else if (type == 'dw') modifier = SlotModifier.doubleWord;
          else if (type == 'tw') modifier = SlotModifier.tripleWord;
        }
        
        slots.add(PuzzleSlot(
          pos: GridPos(x, y),
          isStart: isStart,
          isBlocked: isBlocked,
          modifier: modifier,
        ));
      }
    }
    
    return slots;
  }

  @override
  List<GameRule> parseRules(List<String> ruleStrings) {
    final parsed = <GameRule>[];
    for (final r in ruleStrings) {
      if (r == 'palindrome_squared') {
        parsed.add(PalindromeRule());
      } else if (r == 'no_discards') {
        parsed.add(const NoDiscardsRule());
      } else if (r.startsWith('minimum_vowels:')) {
        final count = int.tryParse(r.split(':')[1]) ?? 1;
        parsed.add(MinimumVowelsRule(count));
      } else if (r.startsWith('minimum_length:')) {
        final count = int.tryParse(r.split(':')[1]) ?? 3;
        parsed.add(MinimumWordLengthRule(count));
      } else if (r == 'consonant_bonus') {
        parsed.add(const ConsonantBonusRule());
      } else if (r == 'no_repeat_letters') {
        parsed.add(const NoRepeatLettersRule());
      } else if (r == 'rising_score') {
        parsed.add(const RisingScoreRule());
      } else if (r.startsWith('letter_ban:')) {
        final letters = r.split(':')[1].toUpperCase();
        parsed.add(LetterBanRule(letters));
      }
    }
    return parsed;
  }
}

