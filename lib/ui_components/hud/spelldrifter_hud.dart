import 'package:flamegame/data/rules/move_resolution.dart';
import 'package:flamegame/game_state/bloc/spelldrifter_bloc.dart';
import 'package:flamegame/game_state/deck_bloc/deck_bloc.dart';
import 'package:flamegame/game_state/level_bloc/level_bloc.dart';
import 'package:flamegame/utils/layouts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';

import 'tile_bag_indicator.dart';

class SpelldrifterHud extends StatelessWidget {
  const SpelldrifterHud({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<LevelBloc, LevelState>(
      builder: (context, levelState) {
        return BlocBuilder<SpelldrifterBloc, SpelldrifterState>(
          builder: (context, gameplayState) {
            final levelName = levelState.level?.name ?? 'ROUND OBJECTIVE';

            return Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: GamePadding.large,
                vertical: GamePadding.medium,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        levelName.toUpperCase(),
                        style: GoogleFonts.outfit(
                          color: Colors.grey.shade400,
                          fontSize: 10,
                          letterSpacing: 2.0,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            '${gameplayState.score} / ${gameplayState.targetScore}',
                            style: GoogleFonts.outfit(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.history, color: Colors.white70),
                            onPressed: () => _showPlayedWords(
                                context, gameplayState.playedWords),
                            constraints: const BoxConstraints(),
                            padding: EdgeInsets.zero,
                          ),
                          if (levelState.activeRuleDescriptions.isNotEmpty) ...[
                            const SizedBox(width: 4),
                            IconButton(
                              icon: Icon(
                                Icons.rule_outlined,
                                color: Colors.deepPurpleAccent.shade100,
                              ),
                              onPressed: () => _showActiveRules(context, levelState),
                              constraints: const BoxConstraints(),
                              padding: EdgeInsets.zero,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                  // Tile Bag
                  BlocBuilder<DeckBloc, DeckState>(
                    builder: (context, deckState) {
                      return TileBagIndicator(
                        remaining: deckState.deck.totalRemaining,
                        drawPile: deckState.deck.drawPile,
                        discardPile: deckState.deck.discardPile,
                      );
                    },
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'DISCARDS',
                        style: GoogleFonts.outfit(
                          color: Colors.grey.shade400,
                          fontSize: 10,
                          letterSpacing: 2.0,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '${gameplayState.discardsRemaining}',
                        style: GoogleFonts.outfit(
                          color: Colors.amber.shade400,
                          fontSize: 32,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showPlayedWords(BuildContext context, List<List<ScoredWord>> turns) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          title: const Text(
            'Words Played',
            style: TextStyle(color: Colors.white),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: turns.isEmpty
                ? const Text(
                    'No words played yet.',
                    style: TextStyle(color: Colors.white70),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    itemCount: turns.length,
                    itemBuilder: (context, index) {
                      final reverseIndex = turns.length - 1 - index;
                      final moveWords = turns[reverseIndex];
                      final totalMoveScore = moveWords.fold(
                        0,
                        (sum, w) => sum + w.score,
                      );

                      return ExpansionTile(
                        initiallyExpanded: index == 0,
                        collapsedIconColor: Colors.white54,
                        iconColor: Colors.white,
                        title: Text(
                          'Move ${reverseIndex + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        trailing: Text(
                          '+$totalMoveScore',
                          style: const TextStyle(
                            color: Colors.amber,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        children: moveWords.map((word) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16.0,
                              vertical: 8.0,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      word.wordData.str.toUpperCase(),
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1.5,
                                      ),
                                    ),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '+${word.score}',
                                          style: const TextStyle(
                                            color: Colors.amberAccent,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        if (word.appliedRules.isNotEmpty)
                                          Text(
                                            word.appliedRules.join(', '),
                                            style: const TextStyle(
                                              color: Colors.deepPurpleAccent,
                                              fontSize: 10,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 4,
                                  runSpacing: 4,
                                  children: word.wordData.tiles.map((t) {
                                    final hasBadge =
                                        t.letterMult.value > 1 ||
                                        t.wordMult.value > 1;
                                    final badge = hasBadge
                                        ? (t.wordMult.value > 1
                                              ? t.wordMult.label
                                              : t.letterMult.label)
                                        : '';
                                    return Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.brown.shade800,
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(
                                          color: Colors.brown.shade600,
                                        ),
                                      ),
                                      child: Text(
                                        '${t.letter.toUpperCase()} ${t.basePoints}${hasBadge ? '  [$badge]' : ''}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                                const SizedBox(height: 4),
                              ],
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(
                'CLOSE',
                style: TextStyle(color: Colors.blueAccent),
              ),
            ),
          ],
        );
      },
    );
  }

  void _showActiveRules(BuildContext context, LevelState levelState) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: Colors.deepPurpleAccent.withAlpha(100),
              width: 1.5,
            ),
          ),
          title: Row(
            children: [
              Icon(
                Icons.rule_outlined,
                color: Colors.deepPurpleAccent.shade100,
                size: 24,
              ),
              const SizedBox(width: 10),
              Text(
                'Active Rules',
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: levelState.activeRuleDescriptions.map((rule) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rule.name.toUpperCase(),
                      style: GoogleFonts.outfit(
                        color: Colors.deepPurpleAccent.shade100,
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      rule.description,
                      style: GoogleFonts.outfit(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'OK',
                style: GoogleFonts.outfit(
                  color: Colors.deepPurpleAccent.shade100,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
