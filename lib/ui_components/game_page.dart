import 'package:flame/game.dart' show GameWidget;
import 'package:flamegame/game.dart';
import 'package:flamegame/game_state/bloc/spelldrifter_bloc.dart';
import 'package:flamegame/game_state/board_bloc/board_bloc.dart';
import 'package:flamegame/game_state/deck_bloc/deck_bloc.dart';
import 'package:flamegame/game_state/hand_bloc/hand_bloc.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

// Components
import 'package:flamegame/ui_components/hud/spelldrifter_hud.dart';
import 'package:flamegame/ui_components/controls/spelldrifter_controls.dart';
import 'package:flamegame/ui_components/overlays/game_over_overlay.dart';
import 'package:flamegame/ui_components/overlays/level_intro_overlay.dart';
import 'package:flamegame/ui_components/level_summary_overlay.dart';

class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

class _GamePageState extends State<GamePage> {
  late final Game game;

  @override
  void initState() {
    super.initState();
    game = Game(
      bloc: context.read<SpelldrifterBloc>(),
      handBloc: context.read<HandBloc>(),
      boardBloc: context.read<BoardBloc>(),
      deckBloc: context.read<DeckBloc>(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                const SpelldrifterHud(),
                Expanded(
                  child: MultiBlocListener(
                    listeners: [
                      BlocListener<SpelldrifterBloc, SpelldrifterState>(
                        listenWhen: (prev, curr) =>
                            curr.invalidMoveTrigger > prev.invalidMoveTrigger,
                        listener: (context, state) {
                          game.playInvalidWords(state.errorTiles);
                        },
                      ),
                      BlocListener<SpelldrifterBloc, SpelldrifterState>(
                        listenWhen: (prev, curr) =>
                            prev.status != GameStatus.scoring &&
                            curr.status == GameStatus.scoring,
                        listener: (context, state) {
                          game.playScoringSequence(state.scoringQueue);
                        },
                      ),
                      BlocListener<SpelldrifterBloc, SpelldrifterState>(
                        listenWhen: (prev, curr) =>
                            prev.status == GameStatus.scoring &&
                            curr.status == GameStatus.playing,
                        listener: (context, state) {
                          context.read<HandBloc>().add(
                                const HandFillRequested(),
                              );
                        },
                      ),
                    ],
                    child: GameWidget(game: game),
                  ),
                ),
                const SpelldrifterControls(),
              ],
            ),
            BlocBuilder<SpelldrifterBloc, SpelldrifterState>(
              buildWhen: (prev, curr) => prev.status != curr.status,
              builder: (context, state) {
                if (state.status == GameStatus.levelComplete) {
                  return const LevelSummaryOverlay();
                }
                if (state.status == GameStatus.gameOver) {
                  return const GameOverOverlay();
                }
                if (state.status == GameStatus.levelIntro) {
                  return const LevelIntroOverlay();
                }
                return const SizedBox.shrink();
              },
            ),
          ],
        ),
      ),
    );
  }
}
