import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flame/game.dart';

class GameAlignment {
  final double x;
  final double y;
  const GameAlignment(this.x, this.y);

  static const topLeft = GameAlignment(-1.0, -1.0);
  static const topCenter = GameAlignment(0.0, -1.0);
  static const topRight = GameAlignment(1.0, -1.0);
  static const centerLeft = GameAlignment(-1.0, 0.0);
  static const center = GameAlignment(0.0, 0.0);
  static const centerRight = GameAlignment(1.0, 0.0);
  static const bottomLeft = GameAlignment(-1.0, 1.0);
  static const bottomCenter = GameAlignment(0.0, 1.0);
  static const bottomRight = GameAlignment(1.0, 1.0);

  Vector2 resolve(Vector2 parentSize, [Vector2? childSize]) {
    final cs = childSize ?? Vector2.zero();
    return Vector2(
      (parentSize.x - cs.x) * ((x + 1) / 2),
      (parentSize.y - cs.y) * ((y + 1) / 2),
    );
  }

  Vector2 resolveWithOffset(
    Vector2 parentSize, {
    Vector2? childSize,
    Vector2? offset,
  }) {
    final base = resolve(parentSize, childSize);
    if (offset != null) base.add(offset);
    return base;
  }

  GameAlignment operator +(GameAlignment other) =>
      GameAlignment(x + other.x, y + other.y);
  GameAlignment operator -(GameAlignment other) =>
      GameAlignment(x - other.x, y - other.y);
  GameAlignment operator *(double factor) =>
      GameAlignment(x * factor, y * factor);

  @override
  String toString() => 'GameAlignment($x, $y)';
}

class GameEdgeInsets {
  final double left;
  final double top;
  final double right;
  final double bottom;

  const GameEdgeInsets.all(double v) : left = v, top = v, right = v, bottom = v;
  const GameEdgeInsets.symmetric({double horizontal = 0, double vertical = 0})
    : left = horizontal,
      right = horizontal,
      top = vertical,
      bottom = vertical;
  const GameEdgeInsets.only({
    this.left = 0,
    this.top = 0,
    this.right = 0,
    this.bottom = 0,
  });
  static const zero = GameEdgeInsets.all(0);

  double get horizontal => left + right;
  double get vertical => top + bottom;

  Vector2 get topLeftOffset => Vector2(left, top);

  Vector2 deflate(Vector2 outer) =>
      Vector2(outer.x - horizontal, outer.y - vertical);
  Vector2 inflate(Vector2 inner) =>
      Vector2(inner.x + horizontal, inner.y + vertical);

  @override
  String toString() => 'GameEdgeInsets(l:$left, t:$top, r:$right, b:$bottom)';
}

extension LayoutExtensions on PositionComponent {
  void sizeToParent({double widthFraction = 1.0, double heightFraction = 1.0}) {
    final p = parent;
    if (p is PositionComponent) {
      size = Vector2(p.size.x * widthFraction, p.size.y * heightFraction);
    } else if (p is FlameGame) {
      size = Vector2(
        p.canvasSize.x * widthFraction,
        p.canvasSize.y * heightFraction,
      );
    }
  }

  Vector2 get parentSize {
    final p = parent;
    if (p is PositionComponent) return p.size;
    if (p is FlameGame) return p.canvasSize;
    return Vector2.zero();
  }

  void alignIn(
    GameAlignment alignment, {
    GameEdgeInsets margin = GameEdgeInsets.zero,
  }) {
    final ps = parentSize;
    final usable = margin.deflate(ps);
    final raw = alignment.resolve(usable, size);
    position = raw + margin.topLeftOffset;

    anchor = Anchor.topLeft;
  }

  void centerInParent() => alignIn(GameAlignment.center);

  void fractionalPosition(double fx, double fy) {
    final ps = parentSize;
    position = Vector2(ps.x * fx, ps.y * fy);
  }

  void placeRightOf(PositionComponent other, {double gap = 0}) {
    position = Vector2(other.position.x + other.size.x + gap, other.position.y);
  }

  void placeLeftOf(PositionComponent other, {double gap = 0}) {
    position = Vector2(other.position.x - size.x - gap, other.position.y);
  }

  void placeBelow(PositionComponent other, {double gap = 0}) {
    position = Vector2(other.position.x, other.position.y + other.size.y + gap);
  }

  void placeAbove(PositionComponent other, {double gap = 0}) {
    position = Vector2(other.position.x, other.position.y - size.y - gap);
  }

  Vector2 get localCenter => size / 2;

  Rect get localRect => size.toRect();

  Vector2 get localBottomRight => size.clone();
}

extension Vector2Helpers on Vector2 {
  Vector2 lerpTo(Vector2 other, double t) => this + (other - this) * t;

  Vector2 clampComponents(double minVal, double maxVal) =>
      Vector2(x.clamp(minVal, maxVal), y.clamp(minVal, maxVal));

  Vector2 scale2(Vector2 other) => Vector2(x * other.x, y * other.y);

  Vector2 snap(double gridSize) => Vector2(
    (x / gridSize).roundToDouble() * gridSize,
    (y / gridSize).roundToDouble() * gridSize,
  );

  double distanceTo(Vector2 other) => (this - other).length;

  bool isInsideRect(Vector2 origin, Vector2 rectSize) =>
      x >= origin.x &&
      y >= origin.y &&
      x <= origin.x + rectSize.x &&
      y <= origin.y + rectSize.y;
}

enum FlexAxis { horizontal, vertical }

enum FlexCrossAlignment { start, center, end }

enum FlexMainAlignment {
  start,
  center,
  end,
  spaceBetween,
  spaceEvenly,
  spaceAround,
}

class FlexComponent extends PositionComponent {
  final FlexAxis axis;
  final FlexMainAlignment mainAlignment;
  final FlexCrossAlignment crossAlignment;
  final double gap;
  final GameEdgeInsets padding;
  final bool wrap;
  final double? maxWidth;

  FlexComponent({
    this.axis = FlexAxis.horizontal,
    this.mainAlignment = FlexMainAlignment.start,
    this.crossAlignment = FlexCrossAlignment.start,
    this.gap = 0,
    this.padding = GameEdgeInsets.zero,
    this.wrap = false,
    this.maxWidth,
    super.position,
    super.size,
    super.scale,
    super.angle,
    super.anchor,
    super.priority,
  });

  final List<PositionComponent> _logicalKids = [];
  bool _needsLayout = true;

  int? _lastRemovedIndex;

  @override
  void onChildrenChanged(Component child, ChildrenChangeType type) {
    super.onChildrenChanged(child, type);
    if (child is PositionComponent) {
      if (type == ChildrenChangeType.added) {
        if (!_logicalKids.contains(child)) {
          // If this child was just removed (e.g. priority change re-sort),
          // re-insert at the same index to preserve logical ordering.
          if (_lastRemovedIndex != null &&
              _lastRemovedIndex! <= _logicalKids.length &&
              _lastRemovedIndex! >= 0) {
            _logicalKids.insert(_lastRemovedIndex!, child);
          } else {
            _logicalKids.add(child);
          }
        }
        _lastRemovedIndex = null;
      } else {
        _lastRemovedIndex = _logicalKids.indexOf(child);
        _logicalKids.remove(child);
      }
      _needsLayout = true;
    }
  }

  void markNeedsLayout() {
    _needsLayout = true;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_needsLayout) {
      _needsLayout = false;
      layout();
    }
  }

  void updateLogicalOrder(List<PositionComponent> newOrder) {
    _logicalKids.clear();
    _logicalKids.addAll(newOrder);
    _needsLayout = true;
  }

  void layout() {
    final kids = _logicalKids;
    if (kids.isEmpty) return;

    final innerSize = padding.deflate(size);
    final startOffset = padding.topLeftOffset;

    double consumedMain = 0;
    int totalFlex = 0;

    for (final k in kids) {
      if (k is FlexExpandedComponent) {
        totalFlex += k.flex;
      } else {
        consumedMain += _main(k.size);
      }
    }
    consumedMain += gap * (kids.length - 1);

    final availableMain = _main(innerSize);
    final availableCross = _cross(innerSize);
    final remainingMain = availableMain - consumedMain;

    final perFlex = totalFlex > 0 && remainingMain > 0
        ? remainingMain / totalFlex
        : 0.0;

    for (final k in kids) {
      if (k is FlexExpandedComponent) {
        final allocatedMain = perFlex * k.flex;
        if (axis == FlexAxis.horizontal) {
          k.onAllocatedSize(Vector2(allocatedMain, availableCross));
        } else {
          k.onAllocatedSize(Vector2(availableCross, allocatedMain));
        }
      }
    }

    double totalMain = 0;
    for (final k in kids) {
      totalMain += _main(k.size);
    }
    totalMain += gap * (kids.length - 1);

    final positions = _distributeMain(kids, totalMain, availableMain);

    for (int i = 0; i < kids.length; i++) {
      final child = kids[i];
      final mainPos = positions[i];
      final crossPos = _crossPosition(child, innerSize);

      // Account for child anchor: startPoint + (relativeAnchor * size)
      final anchorOffset = Vector2(
        child.anchor.x,
        child.anchor.y,
      ).scale2(child.size);

      if (axis == FlexAxis.horizontal) {
        child.position =
            startOffset + Vector2(mainPos, crossPos) + anchorOffset;
      } else {
        child.position =
            startOffset + Vector2(crossPos, mainPos) + anchorOffset;
      }
    }
  }

  List<PositionComponent> get logicalChildren => _logicalKids;

  Vector2? slotPosition(int index) {
    final all = slotPositions();
    if (index < 0 || index >= all.length) return null;
    return all[index];
  }

  List<Vector2> slotPositions() => slotPositionsFor(logicalChildren);

  /// Compute slot positions for an explicit subset of components.
  /// Use this when some children should be excluded from layout
  /// (e.g. locked tiles that have left the row visually).
  List<Vector2> slotPositionsFor(List<PositionComponent> subset) {
    if (subset.isEmpty) return [];

    final innerSize = padding.deflate(size);
    final startOffset = padding.topLeftOffset;

    final rows = <List<PositionComponent>>[];
    final rowWidths = <double>[];
    final rowHeights = <double>[];

    List<PositionComponent> currentRow = [];
    double currentMain = 0;
    double currentCross = 0;

    for (final k in subset) {
      final childMain = _main(k.size);
      final childCross = _cross(k.size);

      if (wrap &&
          maxWidth != null &&
          currentRow.isNotEmpty &&
          (currentMain + gap + childMain > maxWidth!)) {
        rows.add(currentRow);
        rowWidths.add(currentMain);
        rowHeights.add(currentCross);
        currentRow = [k];
        currentMain = childMain;
        currentCross = childCross;
      } else {
        if (currentRow.isNotEmpty) currentMain += gap;
        currentMain += childMain;
        if (childCross > currentCross) currentCross = childCross;
        currentRow.add(k);
      }
    }
    if (currentRow.isNotEmpty) {
      rows.add(currentRow);
      rowWidths.add(currentMain);
      rowHeights.add(currentCross);
    }

    final result = <Vector2>[];
    double crossCursor = 0;

    // Use the component's actual size for centering — this must match
    // what layout() uses (availableMain = _main(innerSize)), otherwise
    // slotPositionsFor computes different positions than layout(), causing
    // false slot swaps and visual tile shifts during drag.
    final maxBoundsMain = _main(innerSize);

    for (int r = 0; r < rows.length; r++) {
      final rList = rows[r];
      final rWidth = rowWidths[r];
      final rHeight = rowHeights[r];

      final mains = _distributeMain(rList, rWidth, maxBoundsMain);

      for (int i = 0; i < rList.length; i++) {
        final child = rList[i];
        final crossLocal = _crossPositionTarget(child, rHeight);
        final crossPos = crossCursor + crossLocal;

        // Account for child anchor
        final anchorOffset = Vector2(
          child.anchor.x,
          child.anchor.y,
        ).scale2(child.size);

        if (axis == FlexAxis.horizontal) {
          result.add(startOffset + Vector2(mains[i], crossPos) + anchorOffset);
        } else {
          result.add(startOffset + Vector2(crossPos, mains[i]) + anchorOffset);
        }
      }
      crossCursor += rHeight + gap;
    }
    return result;
  }

  int indexOfChild(PositionComponent child) => logicalChildren.indexOf(child);

  void swapChildren(int indexA, int indexB) {
    final kids = _logicalKids;
    if (indexA < 0 || indexB < 0) return;
    if (indexA >= kids.length || indexB >= kids.length) return;
    if (indexA == indexB) return;

    final childA = kids[indexA];
    final childB = kids[indexB];
    kids[indexA] = childB;
    kids[indexB] = childA;
    layout();
  }

  double _main(Vector2 v) => axis == FlexAxis.horizontal ? v.x : v.y;
  double _cross(Vector2 v) => axis == FlexAxis.horizontal ? v.y : v.x;

  double _crossPositionTarget(PositionComponent child, double targetCrossSize) {
    switch (crossAlignment) {
      case FlexCrossAlignment.start:
        return 0;
      case FlexCrossAlignment.center:
        return (targetCrossSize - _cross(child.size)) / 2;
      case FlexCrossAlignment.end:
        return targetCrossSize - _cross(child.size);
    }
  }

  double _crossPosition(PositionComponent child, Vector2 inner) =>
      _crossPositionTarget(child, _cross(inner));

  List<double> _distributeMain(
    List<PositionComponent> items,
    double totalMain,
    double available,
  ) {
    final count = items.length;
    final offsets = <double>[];
    double cursor = 0;

    switch (mainAlignment) {
      case FlexMainAlignment.start:
        for (int i = 0; i < count; i++) {
          offsets.add(cursor);
          cursor += _main(items[i].size) + gap;
        }
        break;
      case FlexMainAlignment.center:
        cursor = (available - totalMain) / 2;
        for (int i = 0; i < count; i++) {
          offsets.add(cursor);
          cursor += _main(items[i].size) + gap;
        }
        break;
      case FlexMainAlignment.end:
        cursor = available - totalMain;
        for (int i = 0; i < count; i++) {
          offsets.add(cursor);
          cursor += _main(items[i].size) + gap;
        }
        break;
      case FlexMainAlignment.spaceBetween:
        if (count == 1) {
          offsets.add((available - totalMain + gap * (count - 1)) / 2);
        } else {
          final contentOnly = totalMain - gap * (count - 1);
          final spacing = (available - contentOnly) / (count - 1);
          for (int i = 0; i < count; i++) {
            offsets.add(cursor);
            cursor += _main(items[i].size) + spacing;
          }
        }
        break;
      case FlexMainAlignment.spaceEvenly:
        final contentOnly = totalMain - gap * (count - 1);
        final spacing = (available - contentOnly) / (count + 1);
        cursor = spacing;
        for (int i = 0; i < count; i++) {
          offsets.add(cursor);
          cursor += _main(items[i].size) + spacing;
        }
        break;
      case FlexMainAlignment.spaceAround:
        final contentOnly = totalMain - gap * (count - 1);
        final spacing = (available - contentOnly) / count;
        cursor = spacing / 2;
        for (int i = 0; i < count; i++) {
          offsets.add(cursor);
          cursor += _main(items[i].size) + spacing;
        }
        break;
    }
    return offsets;
  }
}

class StackComponent extends PositionComponent {
  final Map<PositionComponent, _StackEntry> _entries = {};

  StackComponent({
    super.position,
    super.size,
    super.scale,
    super.angle,
    super.anchor,
    super.priority,
  });

  void addAligned(
    PositionComponent child,
    GameAlignment alignment, {
    GameEdgeInsets margin = GameEdgeInsets.zero,
    Vector2? offset,
  }) {
    _entries[child] = _StackEntry(alignment, margin, offset);
    add(child);
  }

  void layout() {
    for (final entry in _entries.entries) {
      final child = entry.key;
      final meta = entry.value;
      final usable = meta.margin.deflate(size);
      final raw = meta.alignment.resolve(usable, child.size);
      child.position = raw + meta.margin.topLeftOffset;
      if (meta.offset != null) child.position.add(meta.offset!);
      child.anchor = Anchor.topLeft;
    }
  }
}

class _StackEntry {
  final GameAlignment alignment;
  final GameEdgeInsets margin;
  final Vector2? offset;
  _StackEntry(this.alignment, this.margin, this.offset);
}

abstract class GamePadding {
  static const double tiny = 4;
  static const double small = 8;
  static const double medium = 16;
  static const double large = 32;
  static const double xlarge = 64;
}

class FlexExpandedComponent extends PositionComponent {
  final int flex;
  final PositionComponent child;

  FlexExpandedComponent({required this.child, this.flex = 1}) {
    add(child);
  }

  void onAllocatedSize(Vector2 allocatedSize) {
    size = allocatedSize;
    child.size = allocatedSize.clone();
    if (child is FlexComponent) {
      (child as FlexComponent).markNeedsLayout();
    }
  }
}
