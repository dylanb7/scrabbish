import 'dart:async';
import 'dart:ui' as ui;
import 'package:flame/components.dart';
import 'package:flame_bloc/flame_bloc.dart';
import 'package:flamegame/animations/letter_tile_animations.dart';
import 'package:flamegame/game.dart';
import 'package:flamegame/game_state/bloc/spelldrifter_bloc.dart';
import 'package:flamegame/game_state/hand_bloc/hand_bloc.dart';
import 'package:flamegame/ui_components/consumable_component.dart';
import 'package:flamegame/ui_components/letter_tile.dart';
import 'package:flamegame/utils/layouts.dart';
import 'package:flutter/material.dart';

class GameTray extends FlexComponent
    with FlameBlocListenable<SpelldrifterBloc, SpelldrifterState>, HasGameReference<Game> {
  GameTray({
    super.gap = 15,
    super.position,
    super.wrap = true,
    super.maxWidth = 650,
    super.mainAlignment = FlexMainAlignment.center,
    super.crossAlignment = FlexCrossAlignment.center,
  });

  StreamSubscription<HandState>? _handSubscription;
  final Map<String, LetterTile> _activeTiles = {};

  @override
  void onMount() {
    super.onMount();
    _updatePosition();
    
    // Subscribe to HandBloc manually since we are already listening to SpelldrifterBloc
    _handSubscription = game.handBloc.stream.listen(_onHandStateChanged);
  }

  @override
  void onInitialState(SpelldrifterState state) {
    super.onInitialState(state);
    // Use the provided state parameter — bloc getter isn't available yet during mount
    final handState = game.handBloc.state;
    if (state.showingInventory) {
      _buildConsumables(state);
    } else {
      _buildTiles(handState);
    }
  }

  @override
  void onRemove() {
    _handSubscription?.cancel();
    super.onRemove();
  }

  @override
  void onNewState(SpelldrifterState state) {
    if (!isMounted) return;
    
    // If visibility toggled, wipe and rebuild
    _syncChildren();
    _updatePosition();
  }

  void _onHandStateChanged(HandState state) {
    if (!isMounted) return;
    if (bloc.state.showingInventory) return; // Ignore hand updates while in pouch mode

    _syncChildren();
  }

  void _syncChildren() {
    final state = bloc.state;
    final handState = game.handBloc.state;

    if (state.showingInventory) {
      _buildConsumables(state);
    } else {
      _buildTiles(handState);
    }
  }

  void _buildConsumables(SpelldrifterState state) {
    final items = state.inventory;
    const double itemSize = 60.0; // Scaled up to match tiles for ergonomics

    final existingIds = logicalChildren.whereType<ConsumableComponent>().map((c) => c.item.id).toSet();
    final newItemIds = items.map((i) => i.id).toSet();

    // If types are mixed, or length differs, clear all for safety
    if (logicalChildren.any((c) => c is LetterTile) || existingIds.length != newItemIds.length || !existingIds.containsAll(newItemIds)) {
       _clearAllChildren();
       
       for (final item in items) {
          add(
            ConsumableComponent(
              item: item,
              size: Vector2.all(itemSize),
              anchor: Anchor.center,
            ),
          );
       }
    }
  }

  void _buildTiles(HandState state) {
    const double tileSize = 60;
    final newTiles = <LetterTile>[];
    final nextActiveTiles = <String, LetterTile>{};

    // If currently showing consumables, wipe them
    if (logicalChildren.any((c) => c is ConsumableComponent)) {
       _clearAllChildren();
    }

    for (final tileData in state.hand.tiles) {
      LetterTile? tile = _activeTiles[tileData.id];
      if (tile == null) {
        tile = LetterTile(
          tile: tileData,
          size: Vector2.all(tileSize),
          anchor: Anchor.center,
        );
        add(tile);
      }
      
      tile.isSelected = state.selectedTileIds.contains(tileData.id);
      tile.isDiscardMode = state.isDiscardMode;
      
      newTiles.add(tile);
      nextActiveTiles[tileData.id] = tile;
    }

    // Remove any tiles that are no longer in the hand
    for (final entry in List.from(_activeTiles.entries)) {
      if (!nextActiveTiles.containsKey(entry.key)) {
        entry.value.removeFromParent();
        _activeTiles.remove(entry.key);
      }
    }

    _activeTiles.clear();
    _activeTiles.addAll(nextActiveTiles);

    updateLogicalOrder(newTiles);

    final count = state.hand.tiles.length;
    if (count > 0) {
      final totalWidth = (count * tileSize) + ((count - 1) * gap);
      size = Vector2(totalWidth, tileSize);
    } else {
      size = Vector2.zero();
    }
    
    _updatePosition();
  }

  void _clearAllChildren() {
    for (final child in logicalChildren.toList()) {
      child.removeFromParent();
    }
    _activeTiles.clear();
    size = Vector2.zero();
  }

  // ── Drag & Drop Logic (Ported from HandRow) ──────────────────────────

  List<PositionComponent>? _activeAssignment;
  int _visualSlot = -1;
  int _originalSlotIndex = -1;
  LetterTile? _draggingTile;

  @override
  void update(double dt) {
    // When a tile is being dragged, we MUST NOT run FlexComponent.layout()
    // because it would reposition tiles and fight the drag system.
    // We override update() to skip the layout pass entirely during drag,
    // and instead just run child updates.
    if (_draggingTile != null) {
      // Only run child updates — skip the _needsLayout check in FlexComponent
      for (final child in children) {
        child.update(dt);
      }
      return;
    }
    super.update(dt);
  }

  @override
  void layout() {
    super.layout();
    for (final child in logicalChildren) {
      if (child is LetterTile) {
        child.logicalPosition.setFrom(child.position);
      }
    }
  }

  void onTileDragStart(LetterTile tile) {
    _draggingTile = tile;

    final unlocked = logicalChildren
        .whereType<LetterTile>()
        .where((t) => !t.isLocked)
        .toList()
        .cast<PositionComponent>();

    _activeAssignment = List<PositionComponent>.from(unlocked);
    _visualSlot = unlocked.indexOf(tile);
    _originalSlotIndex = _visualSlot;
  }

  void onTileDragUpdate(LetterTile tile, Vector2 effectivePos) {
    final assignment = _activeAssignment;
    if (assignment == null || _visualSlot < 0) return;

    final slots = slotPositionsFor(assignment);
    if (slots.isEmpty) return;

    int nearestSlot = 0;
    double nearestDist = double.infinity;
    for (int i = 0; i < slots.length; i++) {
      final dist = (slots[i].x - effectivePos.x).abs();
      if (dist < nearestDist) {
        nearestDist = dist;
        nearestSlot = i;
      }
    }

    if (nearestSlot == _visualSlot) return;

    final oldSlot = _visualSlot;

    assignment.removeAt(oldSlot);
    assignment.insert(nearestSlot, tile);
    _visualSlot = nearestSlot;

    for (int i = 0; i < assignment.length; i++) {
      final t = assignment[i];
      if (t == tile) continue;

      if (t is LetterTile) {
        final oldLogical = t.logicalPosition.clone();
        t.logicalPosition.setFrom(slots[i]);
        final offset = oldLogical - slots[i];
        if (offset.length2 > 0.1) {
          t.addTrack(
            SlideToSlotTrack(
              from: offset,
              to: Vector2.zero(),
              duration: const Duration(milliseconds: 200),
            ),
          );
        }
      }
    }

    final slotDelta = slots[nearestSlot] - slots[oldSlot];
    tile.logicalPosition.setFrom(slots[nearestSlot]);
    tile.dragOrigin = slots[nearestSlot].clone();
    tile.adjustDragOffset(-slotDelta);
  }

  void onTileDrop(LetterTile tile) {
    _draggingTile = null;
    final currentSlot = _visualSlot;

    if (_originalSlotIndex != -1 &&
        currentSlot != _originalSlotIndex &&
        currentSlot != -1) {
      game.handBloc.add(HandTileSwapped(_originalSlotIndex, currentSlot));

      final kids = logicalChildren.toList();
      kids.remove(tile);

      int unlocCount = 0;
      int insertIdx = kids.length;
      for (int i = 0; i < kids.length; i++) {
        final k = kids[i];
        if (k is LetterTile && !k.isLocked) {
          if (unlocCount == currentSlot) {
            insertIdx = i;
            break;
          }
          unlocCount++;
        }
      }
      kids.insert(insertIdx, tile);
      updateLogicalOrder(kids);
    }

    _activeAssignment = null;
    _visualSlot = -1;
    _originalSlotIndex = -1;

    // Re-run layout on next frame to re-sync tile positions after drag
    markNeedsLayout();
  }

  // ── Positioning & Background ────────────────────────────────────────

  static const double _trayPaddingH = 20.0;
  static const double _trayPaddingV = 14.0;
  static const double _bottomMargin = 16.0;

  void _updatePosition() {
    if (!isMounted) return;

    final gameSize = findGame()?.canvasSize;
    if (gameSize == null) return;
    
    // Scale container to content, accounting for wrap layout
    if (logicalChildren.isNotEmpty) {
       final tileSize = 60.0;
       final count = logicalChildren.length;
       final effectiveMax = maxWidth ?? double.infinity;
       final step = tileSize + gap;

       // Calculate how many items fit per row
       // First item doesn't need gap, subsequent items need (tileSize + gap)
       int perRow = 1;
       if (effectiveMax < double.infinity) {
         perRow = ((effectiveMax - tileSize) / step).floor() + 1;
         if (perRow < 1) perRow = 1;
       } else {
         perRow = count;
       }

       final rowCount = (count / perRow).ceil();
       final itemsInWidestRow = count >= perRow ? perRow : count;
       final totalWidth = (itemsInWidestRow * tileSize) + ((itemsInWidestRow - 1) * gap);
       final totalHeight = (rowCount * tileSize) + ((rowCount - 1) * gap);
       size = Vector2(totalWidth, totalHeight);
    } else {
       size = Vector2.zero();
    }

    position = Vector2(
      (gameSize.x - size.x) / 2,
      gameSize.y - size.y - _bottomMargin,
    );
    anchor = Anchor.topLeft;
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _updatePosition();
  }

  @override
  void render(Canvas canvas) {
    if (logicalChildren.isEmpty) return;
    
    final trayRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        -_trayPaddingH,
        -_trayPaddingV,
        size.x + _trayPaddingH * 2,
        size.y + _trayPaddingV * 2,
      ),
      const Radius.circular(16),
    );

    final bgPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, -_trayPaddingV),
        Offset(0, size.y + _trayPaddingV),
        [const Color(0xFF1A1A2E), const Color(0xFF0F0F1A)],
      );
    canvas.drawRRect(trayRect, bgPaint);

    final borderPaint = Paint()
      ..color = const Color(0x30FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawRRect(trayRect, borderPaint);

    super.render(canvas);
  }
}
