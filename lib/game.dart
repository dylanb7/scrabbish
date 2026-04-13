import 'dart:ui';
import 'package:flame_bloc/flame_bloc.dart';

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flamegame/animation_system/animation_manager.dart';
import 'package:flamegame/data/models/board_model.dart';
import 'package:flamegame/game_state/bloc/spelldrifter_bloc.dart';
import 'package:flamegame/game_state/board_bloc/board_bloc.dart';
import 'package:flamegame/game_state/deck_bloc/deck_bloc.dart';
import 'package:flamegame/game_state/hand_bloc/hand_bloc.dart';
import 'package:flamegame/ui_components/letter_target.dart';
import 'package:flamegame/ui_components/consumable_component.dart';
import 'package:flamegame/ui_components/letter_tile.dart';
import 'package:flamegame/movable_tile_system/receiver_tile.dart';
import 'package:flamegame/movable_tile_system/seeker_tile.dart';
import 'package:flamegame/movable_tile_system/tile_states.dart';
import 'package:flamegame/ui_components/floating_score_text.dart';
import 'package:flamegame/data/rules/move_resolution.dart';
import 'package:flamegame/data/models/tile_model.dart';
import 'package:flamegame/ui_components/game_tray.dart';
import 'package:flamegame/ui_components/puzzle_board.dart';
import 'package:flamegame/animations/letter_tile_animations.dart';
import 'package:flutter/material.dart' show Colors;

import 'package:flamegame/movable_tile_system/movable_tile_system.dart';
import 'package:flamegame/utils/layouts.dart';

class Game extends FlameGame<World>
    with MovableTileSystem, TileEventHooks, ScrollDetector, TapCallbacks {
  final SpelldrifterBloc bloc;
  final HandBloc handBloc;
  final BoardBloc boardBloc;
  final DeckBloc deckBloc;

  Game({
    required this.bloc,
    required this.handBloc,
    required this.boardBloc,
    required this.deckBloc,
  }) : super(world: World());

  @override
  Future<void> onLoad() async {
    await add(AnimationManager());

    world.add(PuzzleBoard()..bloc = boardBloc);

    await add(
      FlameMultiBlocProvider(
        providers: [
          FlameBlocProvider<SpelldrifterBloc, SpelldrifterState>.value(
            value: bloc,
          ),
          FlameBlocProvider<HandBloc, HandState>.value(value: handBloc),
          FlameBlocProvider<BoardBloc, BoardState>.value(value: boardBloc),
          FlameBlocProvider<DeckBloc, DeckState>.value(value: deckBloc),
        ],
        children: [_LevelStateSyncListener(), _ViewportContentWrapper()],
      ),
    );

    _dealInitialHand();
  }

  Future<void> _dealInitialHand() async {
    if (deckBloc.state.deck.drawPile.isEmpty) {
      await deckBloc.stream.firstWhere((s) => s.deck.drawPile.isNotEmpty);
    }

    handBloc.add(const HandDrawRequested(7));
  }

  double _baseZoom = 1.0;
  double _boardWorldW = 465.0;
  double _boardWorldH = 465.0;
  static const double _minZoomScale = 0.8;
  static const double _maxZoom = 3.0;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _fitBoardToViewport(size);
  }

  void _fitBoardToViewport(Vector2 viewportSize) {
    const handRowHeight = 104.0;
    final availableWidth = viewportSize.x;
    final availableHeight = viewportSize.y - handRowHeight;

    const tileSize = 80.0;
    const tileGap = 5.0;

    final boardPadding = GamePadding.large;
    final boardState = boardBloc.state;
    final layout = boardState.board.layout;

    const step = tileSize + tileGap;

    if (layout.isNotEmpty) {
      final minX = layout.map((s) => s.pos.x).reduce((a, b) => a < b ? a : b);
      final maxX = layout.map((s) => s.pos.x).reduce((a, b) => a > b ? a : b);
      final minY = layout.map((s) => s.pos.y).reduce((a, b) => a < b ? a : b);
      final maxY = layout.map((s) => s.pos.y).reduce((a, b) => a > b ? a : b);

      _boardWorldW = (maxX - minX + 1) * step;
      _boardWorldH = (maxY - minY + 1) * step;
    } else {
      _boardWorldW = 5 * step;
      _boardWorldH = 5 * step;
    }

    final zoomX = availableWidth / (_boardWorldW + boardPadding);
    final zoomY = availableHeight / (_boardWorldH + boardPadding);
    _baseZoom = (zoomX < zoomY ? zoomX : zoomY).clamp(0.5, _maxZoom);
    camera.viewfinder.zoom = _baseZoom;

    final anchorY = 0.5 - (handRowHeight / 2) / viewportSize.y;
    camera.viewfinder.anchor = Anchor(0.5, anchorY);
    camera.viewfinder.position = Vector2(0, 0);
  }

  @override
  void onScroll(PointerScrollInfo info) {
    final delta = info.scrollDelta.global.y;
    final zoomDelta = delta > 0 ? 0.9 : 1.1;
    final minZoom = _baseZoom * _minZoomScale;
    camera.viewfinder.zoom = (camera.viewfinder.zoom * zoomDelta).clamp(
      minZoom,
      _maxZoom,
    );
    _clampCameraPosition();
  }

  void _clampCameraPosition() {
    final zoom = camera.viewfinder.zoom;
    final viewportW = canvasSize.x / zoom;
    final viewportH = canvasSize.y / zoom;

    final boardHalfW = _boardWorldW / 2;
    final boardHalfH = _boardWorldH / 2;

    final rangeX = (boardHalfW - viewportW / 2).clamp(0.0, double.infinity);
    final rangeY = (boardHalfH - viewportH / 2).clamp(0.0, double.infinity);

    final pos = camera.viewfinder.position;
    pos.x = pos.x.clamp(-rangeX, rangeX);
    pos.y = pos.y.clamp(-rangeY, rangeY);
    camera.viewfinder.position = pos;
  }

  @override
  void onSeekerStart<T>(SeekerTile<T> seeker) {
    if (!activeBroadcasts.contains(BroadcastEvent.onStart)) return;

    if (seeker is LetterTile) {
      for (final target in receivers.whereType<LetterTarget>()) {
        if (target.accepts(seeker as LetterTile)) {
          target.applyState(ReceiverPotential<TileData>());
        }
      }
    } else if (seeker is ConsumableComponent) {
      for (final target in receivers.whereType<LetterTarget>()) {
        if (target.piece != null && !target.isBlocked) {
          target.applyState(ReceiverPotential<TileData>());
        }
      }
    }
  }

  @override
  void onSeekerEnd<T>(SeekerTile<T> seeker) {
    if (!activeBroadcasts.contains(BroadcastEvent.onStart)) return;
    if (seeker is! LetterTile && seeker is! ConsumableComponent) return;

    for (final target in receivers.whereType<LetterTarget>()) {
      target.applyState(ReceiverDormant<TileData>());
    }
  }

  @override
  void onSeekerAccept<T>(SeekerTile<T> seeker, ReceiverTile<T> target) {
    if (!activeBroadcasts.contains(BroadcastEvent.onStart)) return;
    if (seeker is! LetterTile && seeker is! ConsumableComponent) return;

    for (final t in receivers.whereType<LetterTarget>()) {
      t.applyState(ReceiverDormant<TileData>());
    }
  }

  @override
  void onSeekerDecline<T>(SeekerTile<T> seeker) {
    if (!activeBroadcasts.contains(BroadcastEvent.onStart)) return;
    if (seeker is! LetterTile && seeker is! ConsumableComponent) return;

    for (final target in receivers.whereType<LetterTarget>()) {
      target.applyState(ReceiverDormant<TileData>());
    }
  }

  Vector2 viewportToWorld(Vector2 viewportPos) {
    return camera.viewfinder.transform.globalToLocal(viewportPos);
  }

  LetterTarget? targetAtWorldPos(Vector2 worldPos) {
    for (final target in receivers.whereType<LetterTarget>()) {
      final localPoint = target.absoluteToLocal(worldPos);
      if (target.containsLocalPoint(localPoint)) {
        return target;
      }
    }
    return null;
  }

  @override
  void onTapDown(TapDownEvent event) {
    final selectedTile = handBloc.state.singleSelectedTile;
    if (selectedTile == null) return;

    final worldPos = viewportToWorld(event.canvasPosition);

    final target = targetAtWorldPos(worldPos);
    if (target == null) return;
    if (target.isBlocked) return;
    if (target.piece != null) return;
    final playable = boardBloc.state.playableArea;
    if (!playable.contains(target.gridPos)) return;

    boardBloc.add(TilePlacedOnBoard(target.gridPos, selectedTile));
    handBloc.add(TileRemovedFromHand(selectedTile));
    handBloc.add(const HandSelectionCleared());
    for (final t in receivers.whereType<LetterTarget>()) {
      t.applyState(ReceiverDormant<TileData>());
    }
  }

  void playInvalidWords(List<GridPos> errorTiles) {
    for (final pos in errorTiles) {
      final target = receivers.whereType<LetterTarget>().firstWhere(
        (t) => t.gridPos == pos,
      );

      target.flashError();

      final tile = target.children.whereType<LetterTile>().firstOrNull;
      if (tile != null) {
        tile.addTrack(InvalidWordTrack());
      }
    }
  }

  Future<void> playScoringSequence(List<ScoredWord> scoringQueue) async {
    int totalAddedScore = 0;

    for (final scoreData in scoringQueue) {
      totalAddedScore += scoreData.score;

      // Phase 1: Raw points
      for (final tileData in scoreData.wordData.tiles) {
        final target = receivers.whereType<LetterTarget>().firstWhere(
          (t) => (t.piece as TileData?)?.id == tileData.id,
          orElse: () => receivers.whereType<LetterTarget>().first,
        );
        final tile = target.children.whereType<LetterTile>().firstOrNull;

        if (tile != null) {
          tile.addTrack(ScoredLetterTrack());

          final basePoints = tileData.basePoints;
          if (basePoints > 0) {
            final textComp = FloatingScoreText(text: '+$basePoints');
            target.add(textComp);
          }
        }
        await Future.delayed(const Duration(milliseconds: 150));
      }

      // Phase 2: Multipliers
      for (final tileData in scoreData.wordData.tiles) {
        bool hasMultiplier = false;
        String multText = '';
        Color multColor = Colors.white;

        if (tileData.letterMult != TileMultiplier.none) {
          hasMultiplier = true;
          multText = 'x${tileData.letterMult.value} LETTER';
          multColor = Colors.blueAccent;
        } else if (tileData.wordMult != TileMultiplier.none) {
          hasMultiplier = true;
          multText = 'x${tileData.wordMult.value} WORD';
          multColor = Colors.orangeAccent;
        }

        if (hasMultiplier) {
          final target = receivers.whereType<LetterTarget>().firstWhere(
            (t) => (t.piece as TileData?)?.id == tileData.id,
            orElse: () => receivers.whereType<LetterTarget>().first,
          );
          final tile = target.children.whereType<LetterTile>().firstOrNull;

          if (tile != null) {
            tile.addTrack(MultiplierImpactTrack());

            final textComp = FloatingScoreText(
              text: multText,
              color: multColor,
              startFontSize: 24.0,
              endFontSize: 36.0,
              duration: const Duration(milliseconds: 1000),
              driftOffset: Vector2(0, -80),
            );
            target.add(textComp);
          }
          await Future.delayed(const Duration(milliseconds: 400));
        }
      }

      // Delay before next word
      await Future.delayed(const Duration(milliseconds: 200));
    }

    // Tell the bloc we are finished so it can commit and give control back
    bloc.add(ScoringSequenceCompleted(totalAddedScore));
  }
}

/// Helper component to synchronize level transitions across blocs.
class _LevelStateSyncListener extends Component
    with
        FlameBlocListenable<SpelldrifterBloc, SpelldrifterState>,
        HasGameReference<Game> {
  String? _lastLevelId;

  @override
  void onInitialState(SpelldrifterState state) {
    super.onInitialState(state);
    _lastLevelId = state.currentLevelId;
  }

  @override
  void onNewState(SpelldrifterState state) {
    if (state.currentLevelId != _lastLevelId) {
      _lastLevelId = state.currentLevelId;
      _resetLevelState();
    }
  }

  Future<void> _resetLevelState() async {
    game.deckBloc.add(DeckInitialized());
    game.handBloc.add(const HandInitialized([]));
    // Re-deal initial hand logic is already handled by deck initialization in Game
    game.handBloc.add(const HandDrawRequested(7));
  }
}

class _ViewportContentWrapper extends Component with HasGameReference<Game> {
  @override
  Future<void> onLoad() async {
    game.camera.viewport.add(
      FlameMultiBlocProvider(
        providers: [
          FlameBlocProvider<SpelldrifterBloc, SpelldrifterState>.value(
            value: game.bloc,
          ),
          FlameBlocProvider<HandBloc, HandState>.value(value: game.handBloc),
        ],
        children: [GameTray(gap: 15, wrap: true, maxWidth: 650)],
      ),
    );
  }
}
