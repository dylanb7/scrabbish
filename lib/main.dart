import 'package:flamegame/data/repositories/board_repository.dart';
import 'package:flamegame/data/repositories/deck_repository.dart';
import 'package:flamegame/data/repositories/hand_repository.dart';
import 'package:flamegame/data/repositories/word_repository.dart';
import 'package:flamegame/data/repositories/rules_repository.dart';
import 'package:flamegame/data/repositories/level_repository.dart';
import 'package:flamegame/game_state/bloc/spelldrifter_bloc.dart';
import 'package:flamegame/game_state/level_bloc/level_bloc.dart';
import 'package:flamegame/ui_components/game_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:flamegame/game_state/hand_bloc/hand_bloc.dart';
import 'package:flamegame/game_state/board_bloc/board_bloc.dart';
import 'package:flamegame/game_state/deck_bloc/deck_bloc.dart';

void main() {
  final deckRepo = DeckRepository();
  final handRepo = HandRepository();
  final boardRepo = BoardRepository();
  final wordRepo = WordRepository();
  final levelRepo = LevelRepository();

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider<LevelBloc>(
          create: (_) => LevelBloc(levelRepository: levelRepo),
        ),
        BlocProvider<DeckBloc>(
          create: (_) =>
              DeckBloc(deckRepository: deckRepo)..add(DeckInitialized()),
        ),
        BlocProvider<BoardBloc>(
          create: (_) => BoardBloc(boardRepository: boardRepo),
        ),
        BlocProvider<HandBloc>(
          create: (_) => HandBloc(
            handRepository: handRepo,
            deckRepository: deckRepo,
            boardRepository: boardRepo,
          ),
        ),
        BlocProvider<SpelldrifterBloc>(
          create: (_) {
            final rulesRepo = RulesRepository(wordRepo);
            return SpelldrifterBloc(
              boardRepository: boardRepo,
              rulesRepository: rulesRepo,
              deckRepository: deckRepo,
              handRepository: handRepo,
            );
          },
        ),
      ],
      child: const SpelldrifterGameApp(),
    ),
  );
}

class SpelldrifterGameApp extends StatelessWidget {
  const SpelldrifterGameApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(scaffoldBackgroundColor: Colors.black),
      home: MultiBlocListener(
        listeners: [
          // 1. When LevelBloc says "level data is ready", tell SpelldrifterBloc to initialize gameplay
          BlocListener<LevelBloc, LevelState>(
            listenWhen: (prev, curr) =>
                prev.status != LevelStatus.loaded &&
                curr.status == LevelStatus.loaded,
            listener: (context, state) {
              if (state.level != null) {
                context.read<SpelldrifterBloc>().add(InitializeLevel(
                      level: state.level!,
                      rules: state.rules,
                      layout: state.layout,
                    ));
              }
            },
          ),
          // 2. When SpelldrifterBloc level changes OR we restart from game over, tell LevelBloc to load
          BlocListener<SpelldrifterBloc, SpelldrifterState>(
            listenWhen: (prev, curr) =>
                prev.currentLevelId != curr.currentLevelId ||
                (prev.status == GameStatus.gameOver &&
                    curr.status == GameStatus.playing),
            listener: (context, state) {
              context
                  .read<LevelBloc>()
                  .add(LevelLoadRequested(state.currentLevelId));
            },
          ),
        ],
        child: const _LevelInitializer(
          child: GamePage(),
        ),
      ),
    );
  }
}

/// A helper widget to trigger the initial level load.
class _LevelInitializer extends StatefulWidget {
  final Widget child;
  const _LevelInitializer({required this.child});

  @override
  State<_LevelInitializer> createState() => _LevelInitializerState();
}

class _LevelInitializerState extends State<_LevelInitializer> {
  @override
  void initState() {
    super.initState();
    // Start by loading level 1
    final currentLevelId = context.read<SpelldrifterBloc>().state.currentLevelId;
    context.read<LevelBloc>().add(LevelLoadRequested(currentLevelId));
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
