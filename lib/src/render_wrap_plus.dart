// Copyright 2014 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

/// @docImport 'package:flutter/widgets.dart';
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

// A 2D vector that uses a [RenderWrapPlus]'s main axis and cross axis as its first and second coordinate axes.
// It represents the same vector as (double mainAxisExtent, double crossAxisExtent).
extension type const _AxisSize._(Size _size) {
  _AxisSize({required double mainAxisExtent, required double crossAxisExtent})
    : this._(Size(mainAxisExtent, crossAxisExtent));
  _AxisSize.fromSize({required Size size, required Axis direction})
    : this._(_convert(size, direction));

  static const _AxisSize empty = _AxisSize._(Size.zero);

  static Size _convert(Size size, Axis direction) => switch (direction) {
    Axis.horizontal => size,
    Axis.vertical => size.flipped,
  };

  double get mainAxisExtent => _size.width;
  double get crossAxisExtent => _size.height;

  Size toSize(Axis direction) => _convert(_size, direction);

  _AxisSize applyConstraints(BoxConstraints constraints, Axis direction) {
    final effectiveConstraints = switch (direction) {
      Axis.horizontal => constraints,
      Axis.vertical => constraints.flipped,
    };
    return _AxisSize._(effectiveConstraints.constrain(_size));
  }

  _AxisSize get flipped => _AxisSize._(_size.flipped);
  _AxisSize operator +(_AxisSize other) => _AxisSize._(
    Size(
      _size.width + other._size.width,
      math.max(_size.height, other._size.height),
    ),
  );
  _AxisSize operator -(_AxisSize other) => _AxisSize._(
    Size(_size.width - other._size.width, _size.height - other._size.height),
  );
}

extension on WrapAlignment {
  (double leadingSpace, double betweenSpace) _distributeSpace(
    double freeSpace,
    double itemSpacing,
    int itemCount,
    bool flipped,
  ) {
    assert(itemCount > 0, 'itemCount must be positive');
    return switch (this) {
      WrapAlignment.start => (flipped ? freeSpace : 0.0, itemSpacing),

      WrapAlignment.end => WrapAlignment.start._distributeSpace(
        freeSpace,
        itemSpacing,
        itemCount,
        !flipped,
      ),
      WrapAlignment.spaceBetween when itemCount < 2 =>
        WrapAlignment.start._distributeSpace(
          freeSpace,
          itemSpacing,
          itemCount,
          flipped,
        ),

      WrapAlignment.center => (freeSpace / 2.0, itemSpacing),
      WrapAlignment.spaceBetween => (
        0,
        freeSpace / (itemCount - 1) + itemSpacing,
      ),
      WrapAlignment.spaceAround => (
        freeSpace / itemCount / 2,
        freeSpace / itemCount + itemSpacing,
      ),
      WrapAlignment.spaceEvenly => (
        freeSpace / (itemCount + 1),
        freeSpace / (itemCount + 1) + itemSpacing,
      ),
    };
  }
}

extension on WrapCrossAlignment {
  WrapCrossAlignment get _flipped => switch (this) {
    WrapCrossAlignment.start => WrapCrossAlignment.end,
    WrapCrossAlignment.end => WrapCrossAlignment.start,
    WrapCrossAlignment.center => WrapCrossAlignment.center,
  };

  double get _alignment => switch (this) {
    WrapCrossAlignment.start => 0,
    WrapCrossAlignment.end => 1,
    WrapCrossAlignment.center => 0.5,
  };
}

class _RunMetrics {
  _RunMetrics(this.leadingChild, this.axisSize);

  _AxisSize axisSize;
  int childCount = 1;
  RenderBox leadingChild;

  /// When set, this is the overflow widget that occupies the last slot in this
  /// run. It may not be reachable via [childAfter]/[childBefore] from the last
  /// regular child (excluded children can sit in between), so [_positionChildren]
  /// uses this field to substitute the correct render box at the last position.
  RenderBox? overflowChild;

  // Look ahead, creates a new run if incorporating the child would exceed the allowed line width.
  _RunMetrics? tryAddingNewChild(
    RenderBox child,
    _AxisSize childSize,
    bool flipMainAxis,
    double spacing,
    double maxMainExtent,
  ) {
    final needsNewRun =
        axisSize.mainAxisExtent +
            childSize.mainAxisExtent +
            spacing -
            maxMainExtent >
        precisionErrorTolerance;
    if (needsNewRun) {
      return _RunMetrics(child, childSize);
    } else {
      axisSize +=
          childSize + _AxisSize(mainAxisExtent: spacing, crossAxisExtent: 0);
      childCount += 1;
      if (flipMainAxis) {
        leadingChild = child;
      }
      return null;
    }
  }
}

/// Parent data for use with [RenderWrapPlus].
class WrapPlusParentData extends ContainerBoxParentData<RenderBox> {}

/// Displays its children in multiple horizontal or vertical runs.
///
/// A [RenderWrapPlus] lays out each child and attempts to place the child adjacent
/// to the previous child in the main axis, given by [direction], leaving
/// [spacing] space in between. If there is not enough space to fit the child,
/// [RenderWrapPlus] creates a new _run_ adjacent to the existing children in the
/// cross axis.
///
/// After all the children have been allocated to runs, the children within the
/// runs are positioned according to the [alignment] in the main axis and
/// according to the [crossAxisAlignment] in the cross axis.
///
/// The runs themselves are then positioned in the cross axis according to the
/// [runSpacing] and [runAlignment].
class RenderWrapPlus extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, WrapPlusParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, WrapPlusParentData> {
  /// Creates a wrap render object.
  ///
  /// By default, the wrap layout is horizontal and both the children and the
  /// runs are aligned to the start.
  RenderWrapPlus({
    List<RenderBox>? children,
    Axis direction = Axis.horizontal,
    WrapAlignment alignment = WrapAlignment.start,
    double spacing = 0.0,
    WrapAlignment runAlignment = WrapAlignment.start,
    double runSpacing = 0.0,
    WrapCrossAlignment crossAxisAlignment = WrapCrossAlignment.start,
    TextDirection? textDirection,
    VerticalDirection verticalDirection = VerticalDirection.down,
    Clip clipBehavior = Clip.none,
    int? maxLines,
    bool hasOverflowWidget = false,
  }) : _direction = direction,
       _alignment = alignment,
       _spacing = spacing,
       _runAlignment = runAlignment,
       _runSpacing = runSpacing,
       _crossAxisAlignment = crossAxisAlignment,
       _textDirection = textDirection,
       _verticalDirection = verticalDirection,
       _clipBehavior = clipBehavior,
       _maxLines = maxLines,
       _hasOverflowWidget = hasOverflowWidget {
    addAll(children);
  }

  /// The direction to use as the main axis.
  ///
  /// For example, if [direction] is [Axis.horizontal], the default, the
  /// children are placed adjacent to one another in a horizontal run until the
  /// available horizontal space is consumed, at which point a subsequent
  /// children are placed in a new run vertically adjacent to the previous run.
  Axis get direction => _direction;
  Axis _direction;
  set direction(Axis value) {
    if (_direction == value) {
      return;
    }
    _direction = value;
    markNeedsLayout();
  }

  /// How the children within a run should be placed in the main axis.
  ///
  /// For example, if [alignment] is [WrapAlignment.center], the children in
  /// each run are grouped together in the center of their run in the main axis.
  ///
  /// Defaults to [WrapAlignment.start].
  ///
  /// See also:
  ///
  ///  * [runAlignment], which controls how the runs are placed relative to each
  ///    other in the cross axis.
  ///  * [crossAxisAlignment], which controls how the children within each run
  ///    are placed relative to each other in the cross axis.
  WrapAlignment get alignment => _alignment;
  WrapAlignment _alignment;
  set alignment(WrapAlignment value) {
    if (_alignment == value) {
      return;
    }
    _alignment = value;
    markNeedsLayout();
  }

  /// How much space to place between children in a run in the main axis.
  ///
  /// For example, if [spacing] is 10.0, the children will be spaced at least
  /// 10.0 logical pixels apart in the main axis.
  ///
  /// If there is additional free space in a run (e.g., because the wrap has a
  /// minimum size that is not filled or because some runs are longer than
  /// others), the additional free space will be allocated according to the
  /// [alignment].
  ///
  /// Defaults to 0.0.
  double get spacing => _spacing;
  double _spacing;
  set spacing(double value) {
    if (_spacing == value) {
      return;
    }
    _spacing = value;
    markNeedsLayout();
  }

  /// How the runs themselves should be placed in the cross axis.
  ///
  /// For example, if [runAlignment] is [WrapAlignment.center], the runs are
  /// grouped together in the center of the overall [RenderWrapPlus] in the cross
  /// axis.
  ///
  /// Defaults to [WrapAlignment.start].
  ///
  /// See also:
  ///
  ///  * [alignment], which controls how the children within each run are placed
  ///    relative to each other in the main axis.
  ///  * [crossAxisAlignment], which controls how the children within each run
  ///    are placed relative to each other in the cross axis.
  WrapAlignment get runAlignment => _runAlignment;
  WrapAlignment _runAlignment;
  set runAlignment(WrapAlignment value) {
    if (_runAlignment == value) {
      return;
    }
    _runAlignment = value;
    markNeedsLayout();
  }

  /// How much space to place between the runs themselves in the cross axis.
  ///
  /// For example, if [runSpacing] is 10.0, the runs will be spaced at least
  /// 10.0 logical pixels apart in the cross axis.
  ///
  /// If there is additional free space in the overall [RenderWrapPlus] (e.g.,
  /// because the wrap has a minimum size that is not filled), the additional
  /// free space will be allocated according to the [runAlignment].
  ///
  /// Defaults to 0.0.
  double get runSpacing => _runSpacing;
  double _runSpacing;
  set runSpacing(double value) {
    if (_runSpacing == value) {
      return;
    }
    _runSpacing = value;
    markNeedsLayout();
  }

  /// How the children within a run should be aligned relative to each other in
  /// the cross axis.
  ///
  /// For example, if this is set to [WrapCrossAlignment.end], and the
  /// [direction] is [Axis.horizontal], then the children within each
  /// run will have their bottom edges aligned to the bottom edge of the run.
  ///
  /// Defaults to [WrapCrossAlignment.start].
  ///
  /// See also:
  ///
  ///  * [alignment], which controls how the children within each run are placed
  ///    relative to each other in the main axis.
  ///  * [runAlignment], which controls how the runs are placed relative to each
  ///    other in the cross axis.
  WrapCrossAlignment get crossAxisAlignment => _crossAxisAlignment;
  WrapCrossAlignment _crossAxisAlignment;
  set crossAxisAlignment(WrapCrossAlignment value) {
    if (_crossAxisAlignment == value) {
      return;
    }
    _crossAxisAlignment = value;
    markNeedsLayout();
  }

  /// Determines the order to lay children out horizontally and how to interpret
  /// `start` and `end` in the horizontal direction.
  ///
  /// If the [direction] is [Axis.horizontal], this controls the order in which
  /// children are positioned (left-to-right or right-to-left), and the meaning
  /// of the [alignment] property's [WrapAlignment.start] and
  /// [WrapAlignment.end] values.
  ///
  /// If the [direction] is [Axis.horizontal], and either the
  /// [alignment] is either [WrapAlignment.start] or [WrapAlignment.end], or
  /// there's more than one child, then the [textDirection] must not be null.
  ///
  /// If the [direction] is [Axis.vertical], this controls the order in
  /// which runs are positioned, the meaning of the [runAlignment] property's
  /// [WrapAlignment.start] and [WrapAlignment.end] values, as well as the
  /// [crossAxisAlignment] property's [WrapCrossAlignment.start] and
  /// [WrapCrossAlignment.end] values.
  ///
  /// If the [direction] is [Axis.vertical], and either the
  /// [runAlignment] is either [WrapAlignment.start] or [WrapAlignment.end], the
  /// [crossAxisAlignment] is either [WrapCrossAlignment.start] or
  /// [WrapCrossAlignment.end], or there's more than one child, then the
  /// [textDirection] must not be null.
  TextDirection? get textDirection => _textDirection;
  TextDirection? _textDirection;
  set textDirection(TextDirection? value) {
    if (_textDirection != value) {
      _textDirection = value;
      markNeedsLayout();
    }
  }

  /// Determines the order to lay children out vertically and how to interpret
  /// `start` and `end` in the vertical direction.
  ///
  /// If the [direction] is [Axis.vertical], this controls which order children
  /// are painted in (down or up), the meaning of the [alignment] property's
  /// [WrapAlignment.start] and [WrapAlignment.end] values.
  ///
  /// If the [direction] is [Axis.vertical], and either the [alignment]
  /// is either [WrapAlignment.start] or [WrapAlignment.end], or there's
  /// more than one child, then the [verticalDirection] must not be null.
  ///
  /// If the [direction] is [Axis.horizontal], this controls the order in which
  /// runs are positioned, the meaning of the [runAlignment] property's
  /// [WrapAlignment.start] and [WrapAlignment.end] values, as well as the
  /// [crossAxisAlignment] property's [WrapCrossAlignment.start] and
  /// [WrapCrossAlignment.end] values.
  ///
  /// If the [direction] is [Axis.horizontal], and either the
  /// [runAlignment] is either [WrapAlignment.start] or [WrapAlignment.end], the
  /// [crossAxisAlignment] is either [WrapCrossAlignment.start] or
  /// [WrapCrossAlignment.end], or there's more than one child, then the
  /// [verticalDirection] must not be null.
  VerticalDirection get verticalDirection => _verticalDirection;
  VerticalDirection _verticalDirection;
  set verticalDirection(VerticalDirection value) {
    if (_verticalDirection != value) {
      _verticalDirection = value;
      markNeedsLayout();
    }
  }

  /// {@macro flutter.material.Material.clipBehavior}
  ///
  /// Defaults to [Clip.none].
  Clip get clipBehavior => _clipBehavior;
  Clip _clipBehavior = Clip.none;
  set clipBehavior(Clip value) {
    if (value != _clipBehavior) {
      _clipBehavior = value;
      markNeedsPaint();
      markNeedsSemanticsUpdate();
    }
  }

  /// An optional maximum number of runs (lines) for the wrap.
  ///
  /// If the children exceed this number of runs, the overflowing children are
  /// not laid out. Set [clipBehavior] to clip any overflow.
  int? get maxLines => _maxLines;
  int? _maxLines;
  set maxLines(int? value) {
    if (_maxLines == value) {
      return;
    }
    _maxLines = value;
    markNeedsLayout();
  }

  /// Whether the last child in the linked list is an overflow widget that
  /// should be conditionally shown only when [maxLines] is set and regular
  /// children are excluded. Derived to [_overflowRenderBox] at layout time
  /// via [lastChild] so it is always valid even on the first build.
  bool get hasOverflowWidget => _hasOverflowWidget;
  bool _hasOverflowWidget;
  set hasOverflowWidget(bool value) {
    if (_hasOverflowWidget == value) {
      return;
    }
    _hasOverflowWidget = value;
    markNeedsLayout();
  }

  // Derived at the start of each layout pass from [lastChild] when
  // [hasOverflowWidget] is true. Not persisted between frames.
  RenderBox? _overflowRenderBox;

  bool get _debugHasNecessaryDirections {
    if (firstChild != null && lastChild != firstChild) {
      // i.e. there's more than one child
      switch (direction) {
        case Axis.horizontal:
          assert(
            textDirection != null,
            'Horizontal $runtimeType with multiple children has a null textDirection, so the layout order is undefined.',
          );
        case Axis.vertical:
          break;
      }
    }
    if (alignment == WrapAlignment.start || alignment == WrapAlignment.end) {
      switch (direction) {
        case Axis.horizontal:
          assert(
            textDirection != null,
            'Horizontal $runtimeType with alignment $alignment has a null textDirection, so the alignment cannot be resolved.',
          );
        case Axis.vertical:
          break;
      }
    }
    if (runAlignment == WrapAlignment.start ||
        runAlignment == WrapAlignment.end) {
      switch (direction) {
        case Axis.horizontal:
          break;
        case Axis.vertical:
          assert(
            textDirection != null,
            'Vertical $runtimeType with runAlignment $runAlignment has a null textDirection, so the alignment cannot be resolved.',
          );
      }
    }
    if (crossAxisAlignment == WrapCrossAlignment.start ||
        crossAxisAlignment == WrapCrossAlignment.end) {
      switch (direction) {
        case Axis.horizontal:
          break;
        case Axis.vertical:
          assert(
            textDirection != null,
            'Vertical $runtimeType with crossAxisAlignment $crossAxisAlignment has a null textDirection, so the alignment cannot be resolved.',
          );
      }
    }
    return true;
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! WrapPlusParentData) {
      child.parentData = WrapPlusParentData();
    }
  }

  @override
  double computeMinIntrinsicWidth(double height) {
    switch (direction) {
      case Axis.horizontal:
        var width = 0.0;
        var child = firstChild;
        while (child != null) {
          width = math.max(width, child.getMinIntrinsicWidth(double.infinity));
          child = childAfter(child);
        }
        return width;
      case Axis.vertical:
        return getDryLayout(BoxConstraints(maxHeight: height)).width;
    }
  }

  @override
  double computeMaxIntrinsicWidth(double height) {
    switch (direction) {
      case Axis.horizontal:
        var width = 0.0;
        var child = firstChild;
        while (child != null) {
          width += child.getMaxIntrinsicWidth(double.infinity);
          child = childAfter(child);
        }
        return width;
      case Axis.vertical:
        return getDryLayout(BoxConstraints(maxHeight: height)).width;
    }
  }

  @override
  double computeMinIntrinsicHeight(double width) {
    switch (direction) {
      case Axis.horizontal:
        return getDryLayout(BoxConstraints(maxWidth: width)).height;
      case Axis.vertical:
        var height = 0.0;
        var child = firstChild;
        while (child != null) {
          height = math.max(
            height,
            child.getMinIntrinsicHeight(double.infinity),
          );
          child = childAfter(child);
        }
        return height;
    }
  }

  @override
  double computeMaxIntrinsicHeight(double width) {
    switch (direction) {
      case Axis.horizontal:
        return getDryLayout(BoxConstraints(maxWidth: width)).height;
      case Axis.vertical:
        var height = 0.0;
        var child = firstChild;
        while (child != null) {
          height += child.getMaxIntrinsicHeight(double.infinity);
          child = childAfter(child);
        }
        return height;
    }
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToHighestActualBaseline(baseline);

  double _getMainAxisExtent(Size childSize) => switch (direction) {
    Axis.horizontal => childSize.width,
    Axis.vertical => childSize.height,
  };

  double _getCrossAxisExtent(Size childSize) => switch (direction) {
    Axis.horizontal => childSize.height,
    Axis.vertical => childSize.width,
  };

  Offset _getOffset(double mainAxisOffset, double crossAxisOffset) =>
      switch (direction) {
        Axis.horizontal => Offset(mainAxisOffset, crossAxisOffset),
        Axis.vertical => Offset(crossAxisOffset, mainAxisOffset),
      };

  (bool flipHorizontal, bool flipVertical) get _areAxesFlipped {
    final flipHorizontal = switch (textDirection ?? TextDirection.ltr) {
      TextDirection.ltr => false,
      TextDirection.rtl => true,
    };
    final flipVertical = switch (verticalDirection) {
      VerticalDirection.down => false,
      VerticalDirection.up => true,
    };
    return switch (direction) {
      Axis.horizontal => (flipHorizontal, flipVertical),
      Axis.vertical => (flipVertical, flipHorizontal),
    };
  }

  @override
  double? computeDryBaseline(
    covariant BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    if (firstChild == null) {
      return null;
    }
    final childConstraints = switch (direction) {
      Axis.horizontal => BoxConstraints(maxWidth: constraints.maxWidth),
      Axis.vertical => BoxConstraints(maxHeight: constraints.maxHeight),
    };

    final (_AxisSize childrenAxisSize, List<_RunMetrics> runMetrics, _) =
        _computeRuns(constraints, ChildLayoutHelper.dryLayoutChild);
    final containerAxisSize = childrenAxisSize.applyConstraints(
      constraints,
      direction,
    );

    var baselineOffset = BaselineOffset.noBaseline;
    void findHighestBaseline(Offset offset, RenderBox child) {
      baselineOffset = baselineOffset.minOf(
        BaselineOffset(child.getDryBaseline(childConstraints, baseline)) +
            offset.dy,
      );
    }

    Size getChildSize(RenderBox child) => child.getDryLayout(childConstraints);
    _positionChildren(
      runMetrics,
      childrenAxisSize,
      containerAxisSize,
      findHighestBaseline,
      getChildSize,
    );
    return baselineOffset.offset;
  }

  @override
  @protected
  Size computeDryLayout(covariant BoxConstraints constraints) =>
      _computeDryLayout(constraints);

  Size _computeDryLayout(
    BoxConstraints constraints, [
    ChildLayouter layoutChild = ChildLayoutHelper.dryLayoutChild,
  ]) {
    final (
      BoxConstraints childConstraints,
      double mainAxisLimit,
    ) = switch (direction) {
      Axis.horizontal => (
        BoxConstraints(maxWidth: constraints.maxWidth),
        constraints.maxWidth,
      ),
      Axis.vertical => (
        BoxConstraints(maxHeight: constraints.maxHeight),
        constraints.maxHeight,
      ),
    };

    var mainAxisExtent = 0.0;
    var crossAxisExtent = 0.0;
    var runMainAxisExtent = 0.0;
    var runCrossAxisExtent = 0.0;
    var childCount = 0;
    var runCount = 1;
    var child = firstChild;
    while (child != null) {
      final childSize = layoutChild(child, childConstraints);
      final childMainAxisExtent = _getMainAxisExtent(childSize);
      final childCrossAxisExtent = _getCrossAxisExtent(childSize);
      // There must be at least one child before we move on to the next run.
      if (childCount > 0 &&
          runMainAxisExtent + childMainAxisExtent + spacing > mainAxisLimit) {
        if (_maxLines != null && runCount >= _maxLines!) {
          break;
        }
        mainAxisExtent = math.max(mainAxisExtent, runMainAxisExtent);
        crossAxisExtent += runCrossAxisExtent + runSpacing;
        runMainAxisExtent = 0.0;
        runCrossAxisExtent = 0.0;
        childCount = 0;
        runCount += 1;
      }
      runMainAxisExtent += childMainAxisExtent;
      runCrossAxisExtent = math.max(runCrossAxisExtent, childCrossAxisExtent);
      if (childCount > 0) {
        runMainAxisExtent += spacing;
      }
      childCount += 1;
      child = childAfter(child);
    }
    crossAxisExtent += runCrossAxisExtent;
    mainAxisExtent = math.max(mainAxisExtent, runMainAxisExtent);

    return constraints.constrain(switch (direction) {
      Axis.horizontal => Size(mainAxisExtent, crossAxisExtent),
      Axis.vertical => Size(crossAxisExtent, mainAxisExtent),
    });
  }

  static Size _getChildSize(RenderBox child) => child.size;
  static void _setChildPosition(Offset offset, RenderBox child) {
    (child.parentData! as WrapPlusParentData).offset = offset;
  }

  bool _hasVisualOverflow = false;

  @override
  void performLayout() {
    final constraints = this.constraints;
    assert(
      _debugHasNecessaryDirections,
      'WrapPlus needs textDirection or verticalDirection',
    );
    if (firstChild == null) {
      size = constraints.smallest;
      _hasVisualOverflow = false;
      return;
    }

    // Derive the overflow render box from lastChild at layout time.
    // This is valid because children are always attached before performLayout
    // is called, including on the first build.
    _overflowRenderBox = _hasOverflowWidget ? lastChild : null;

    final (
      _AxisSize childrenAxisSize,
      List<_RunMetrics> runMetrics,
      RenderBox? firstExcludedChild,
    ) = _computeRuns(
      constraints,
      ChildLayoutHelper.layoutChild,
    );
    final containerAxisSize = childrenAxisSize.applyConstraints(
      constraints,
      direction,
    );
    size = containerAxisSize.toSize(direction);
    final freeAxisSize = containerAxisSize - childrenAxisSize;
    // Whether the overflow widget should be hidden (not placed in any run).
    final overflowWidgetHidden =
        _overflowRenderBox != null &&
        !runMetrics.any((run) => run.overflowChild != null);
    _hasVisualOverflow =
        freeAxisSize.mainAxisExtent < 0.0 ||
        freeAxisSize.crossAxisExtent < 0.0 ||
        firstExcludedChild != null ||
        overflowWidgetHidden;
    _positionChildren(
      runMetrics,
      freeAxisSize,
      containerAxisSize,
      _setChildPosition,
      _getChildSize,
    );
    // Position excluded children outside the visible area so they don't overlap content.
    // Stop before _overflowRenderBox — it may be visible (handled separately below).
    if (firstExcludedChild != null) {
      final hiddenOffset = Offset(size.width + 1, size.height + 1);
      for (
        RenderBox? child = firstExcludedChild;
        child != null && child != _overflowRenderBox;
        child = childAfter(child)
      ) {
        _setChildPosition(hiddenOffset, child);
      }
    }
    // Hide the overflow widget if it was not placed in any run (all children fit
    // or maxLines is null). _hasVisualOverflow is already true in this case so
    // the clip in paint() will prevent it from appearing on screen.
    if (overflowWidgetHidden) {
      _setChildPosition(
        Offset(size.width + 1, size.height + 1),
        _overflowRenderBox!,
      );
    }
  }

  (
    _AxisSize childrenSize,
    List<_RunMetrics> runMetrics,
    RenderBox? firstExcludedChild,
  )
  _computeRuns(BoxConstraints constraints, ChildLayouter layoutChild) {
    if (_overflowRenderBox != null) {
      return _computeRunsWithOverflow(constraints, layoutChild);
    }
    assert(firstChild != null, 'WrapPlus has no children');
    final (
      BoxConstraints childConstraints,
      double mainAxisLimit,
    ) = switch (direction) {
      Axis.horizontal => (
        BoxConstraints(maxWidth: constraints.maxWidth),
        constraints.maxWidth,
      ),
      Axis.vertical => (
        BoxConstraints(maxHeight: constraints.maxHeight),
        constraints.maxHeight,
      ),
    };

    final (bool flipMainAxis, _) = _areAxesFlipped;
    final spacing = this.spacing;
    final runMetrics = <_RunMetrics>[];

    _RunMetrics? currentRun;
    var childrenAxisSize = _AxisSize.empty;
    RenderBox? firstExcludedChild;
    for (var child = firstChild; child != null; child = childAfter(child)) {
      final childSize = _AxisSize.fromSize(
        size: layoutChild(child, childConstraints),
        direction: direction,
      );
      if (firstExcludedChild != null) {
        continue;
      }
      final newRun = currentRun == null
          ? _RunMetrics(child, childSize)
          : currentRun.tryAddingNewChild(
              child,
              childSize,
              flipMainAxis,
              spacing,
              mainAxisLimit,
            );
      if (newRun != null) {
        if (_maxLines != null && runMetrics.length >= _maxLines!) {
          firstExcludedChild = child;
          continue;
        }
        runMetrics.add(newRun);
        childrenAxisSize += currentRun?.axisSize.flipped ?? _AxisSize.empty;
        currentRun = newRun;
      }
    }
    assert(runMetrics.isNotEmpty, 'runMetrics must not be empty');
    final totalRunSpacing = runSpacing * (runMetrics.length - 1);
    childrenAxisSize +=
        _AxisSize(mainAxisExtent: totalRunSpacing, crossAxisExtent: 0) +
        currentRun!.axisSize.flipped;
    return (childrenAxisSize.flipped, runMetrics, firstExcludedChild);
  }

  (_AxisSize, List<_RunMetrics>, RenderBox?) _computeRunsWithOverflow(
    BoxConstraints constraints,
    ChildLayouter layoutChild,
  ) {
    assert(_overflowRenderBox != null, 'overflow widget is missing');
    assert(firstChild != null, 'WrapPlus has no children');
    final overflow = _overflowRenderBox!;
    final (
      BoxConstraints childConstraints,
      double mainAxisLimit,
    ) = switch (direction) {
      Axis.horizontal => (
        BoxConstraints(maxWidth: constraints.maxWidth),
        constraints.maxWidth,
      ),
      Axis.vertical => (
        BoxConstraints(maxHeight: constraints.maxHeight),
        constraints.maxHeight,
      ),
    };
    final (bool flipMainAxis, _) = _areAxesFlipped;
    final spacing = this.spacing;

    // Flutter requires all children to be laid out, so we do it up-front.
    final sizes = <RenderBox, _AxisSize>{};
    for (var child = firstChild; child != null; child = childAfter(child)) {
      sizes[child] = _AxisSize.fromSize(
        size: layoutChild(child, childConstraints),
        direction: direction,
      );
    }
    final overflowSize = sizes[overflow]!;

    // Pack regular children (skipping overflow) into runs, respecting maxLines.
    final runMetrics = <_RunMetrics>[];
    _RunMetrics? currentRun;
    var childrenAxisSize = _AxisSize.empty;
    RenderBox? firstExcludedChild;

    for (var child = firstChild; child != null; child = childAfter(child)) {
      if (child == overflow) continue;
      if (firstExcludedChild != null) continue;

      final childSize = sizes[child]!;
      if (currentRun == null) {
        currentRun = _RunMetrics(child, childSize);
        runMetrics.add(currentRun);
      } else {
        final newRun = currentRun.tryAddingNewChild(
          child,
          childSize,
          flipMainAxis,
          spacing,
          mainAxisLimit,
        );
        if (newRun != null) {
          if (_maxLines != null && runMetrics.length >= _maxLines!) {
            firstExcludedChild = child;
            continue;
          }
          childrenAxisSize += currentRun.axisSize.flipped;
          runMetrics.add(newRun);
          currentRun = newRun;
        }
      }
    }

    // Only show the overflow widget when some regular children were excluded.
    // If everything fits (or maxLines is unset), return runs without overflow so
    // it can be hidden by performLayout.
    if (firstExcludedChild == null) {
      assert(runMetrics.isNotEmpty, 'runMetrics must have at least one run');
      final totalRunSpacing = runSpacing * (runMetrics.length - 1);
      childrenAxisSize +=
          _AxisSize(mainAxisExtent: totalRunSpacing, crossAxisExtent: 0) +
          currentRun!.axisSize.flipped;
      return (childrenAxisSize.flipped, runMetrics, null);
    }

    // Some regular children overflow — place the overflow widget last.
    if (currentRun == null) {
      // No regular children — overflow is the only item.
      currentRun = _RunMetrics(overflow, overflowSize)
        ..overflowChild = overflow;
      runMetrics.add(currentRun);
    } else {
      final newRun = currentRun.tryAddingNewChild(
        overflow,
        overflowSize,
        flipMainAxis,
        spacing,
        mainAxisLimit,
      );
      if (newRun == null) {
        // Overflow fits in the current last run.
        currentRun.overflowChild = overflow;
      } else if (_maxLines == null || runMetrics.length < _maxLines!) {
        // Not at the line limit — start a new run for overflow.
        childrenAxisSize += currentRun.axisSize.flipped;
        runMetrics.add(newRun);
        currentRun = newRun..overflowChild = overflow;
      } else {
        // At the line limit — remove trailing children from the last run until
        // overflow fits alongside the remaining children.

        // Collect the last run's children in linked-list forward order.
        final runChildren = <RenderBox>[];
        if (!flipMainAxis) {
          RenderBox? c = currentRun.leadingChild;
          for (var i = 0; i < currentRun.childCount; i++, c = childAfter(c)) {
            if (c == null) break;
            runChildren.add(c);
          }
        } else {
          // leadingChild is the last in linked-list order for flipMainAxis; go backwards then reverse.
          final reversed = <RenderBox>[];
          RenderBox? c = currentRun.leadingChild;
          for (var i = 0; i < currentRun.childCount; i++, c = childBefore(c)) {
            if (c == null) break;
            reversed.add(c);
          }
          runChildren.addAll(reversed.reversed);
        }

        // Find the largest prefix of runChildren that fits alongside overflow.
        var keepCount = runChildren.length;
        while (keepCount > 0) {
          var prefixMainSize = 0.0;
          for (var i = 0; i < keepCount; i++) {
            if (i > 0) prefixMainSize += spacing;
            prefixMainSize += sizes[runChildren[i]]!.mainAxisExtent;
          }
          if (prefixMainSize + spacing + overflowSize.mainAxisExtent <=
              mainAxisLimit + precisionErrorTolerance) {
            break;
          }
          keepCount--;
        }

        // Children beyond keepCount become excluded (firstExcludedChild is the first in list order).
        if (keepCount < runChildren.length) {
          firstExcludedChild = runChildren[keepCount];
        }

        // Rebuild the last run with the kept children + overflow.
        runMetrics.removeLast();
        if (keepCount == 0) {
          currentRun = _RunMetrics(overflow, overflowSize);
        } else {
          currentRun = _RunMetrics(runChildren[0], sizes[runChildren[0]]!);
          for (var i = 1; i < keepCount; i++) {
            currentRun.tryAddingNewChild(
              runChildren[i],
              sizes[runChildren[i]]!,
              flipMainAxis,
              spacing,
              mainAxisLimit,
            );
          }
          currentRun.tryAddingNewChild(
            overflow,
            overflowSize,
            flipMainAxis,
            spacing,
            mainAxisLimit,
          );
        }
        currentRun.overflowChild = overflow;
        runMetrics.add(currentRun);
      }
    }

    assert(
      runMetrics.isNotEmpty,
      'runMetrics must have at least one run (the overflow widget)',
    );
    final totalRunSpacing = runSpacing * (runMetrics.length - 1);
    childrenAxisSize +=
        _AxisSize(mainAxisExtent: totalRunSpacing, crossAxisExtent: 0) +
        currentRun.axisSize.flipped;
    return (childrenAxisSize.flipped, runMetrics, firstExcludedChild);
  }

  void _positionChildren(
    List<_RunMetrics> runMetrics,
    _AxisSize freeAxisSize,
    _AxisSize containerAxisSize,
    void Function(Offset, RenderBox) positionChild,
    Size Function(RenderBox) getChildSize,
  ) {
    assert(runMetrics.isNotEmpty, 'runMetrics must not be empty');

    final spacing = this.spacing;

    final double crossAxisFreeSpace = math.max(0, freeAxisSize.crossAxisExtent);

    final (bool flipMainAxis, bool flipCrossAxis) = _areAxesFlipped;
    final effectiveCrossAlignment = flipCrossAxis
        ? crossAxisAlignment._flipped
        : crossAxisAlignment;
    final (double runLeadingSpace, double runBetweenSpace) = runAlignment
        ._distributeSpace(
          crossAxisFreeSpace,
          runSpacing,
          runMetrics.length,
          flipCrossAxis,
        );
    final nextChild = flipMainAxis ? childBefore : childAfter;

    var runCrossAxisOffset = runLeadingSpace;
    final runs = flipCrossAxis ? runMetrics.reversed : runMetrics;
    for (final run in runs) {
      final runCrossAxisExtent = run.axisSize.crossAxisExtent;
      final childCount = run.childCount;

      final double mainAxisFreeSpace = math.max(
        0,
        containerAxisSize.mainAxisExtent - run.axisSize.mainAxisExtent,
      );
      final (double childLeadingSpace, double childBetweenSpace) = alignment
          ._distributeSpace(
            mainAxisFreeSpace,
            spacing,
            childCount,
            flipMainAxis,
          );

      var childMainAxisOffset = childLeadingSpace;

      var remainingChildCount = run.childCount;
      for (
        RenderBox? child = run.leadingChild;
        child != null && remainingChildCount > 0;
        child = nextChild(child), remainingChildCount -= 1
      ) {
        // When this is the last slot and the run has an overflow child, use it
        // directly. The linked-list child at this point may be an excluded child
        // (positioned off-screen) rather than the overflow widget when maxLines
        // removes some children and they sit between the run's regular children
        // and the overflow widget in the linked list.
        final effectiveChild =
            remainingChildCount == 1 &&
                run.overflowChild != null &&
                !flipMainAxis
            ? run.overflowChild!
            : child;
        final _AxisSize(
          mainAxisExtent: double childMainAxisExtent,
          crossAxisExtent: double childCrossAxisExtent,
        ) = _AxisSize.fromSize(
          size: getChildSize(effectiveChild),
          direction: direction,
        );
        final childCrossAxisOffset =
            effectiveCrossAlignment._alignment *
            (runCrossAxisExtent - childCrossAxisExtent);
        positionChild(
          _getOffset(
            childMainAxisOffset,
            runCrossAxisOffset + childCrossAxisOffset,
          ),
          effectiveChild,
        );
        childMainAxisOffset += childMainAxisExtent + childBetweenSpace;
      }
      runCrossAxisOffset += runCrossAxisExtent + runBetweenSpace;
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);

  @override
  void paint(PaintingContext context, Offset offset) {
    // TODO(ianh): move the debug flex overflow paint logic somewhere common so
    // it can be reused here
    final effectiveClip = _hasVisualOverflow && clipBehavior == Clip.none
        ? Clip.hardEdge
        : clipBehavior;
    if (_hasVisualOverflow && effectiveClip != Clip.none) {
      _clipRectLayer.layer = context.pushClipRect(
        needsCompositing,
        offset,
        Offset.zero & size,
        defaultPaint,
        clipBehavior: effectiveClip,
        oldLayer: _clipRectLayer.layer,
      );
    } else {
      _clipRectLayer.layer = null;
      defaultPaint(context, offset);
    }
  }

  final LayerHandle<ClipRectLayer> _clipRectLayer =
      LayerHandle<ClipRectLayer>();

  @override
  void dispose() {
    _clipRectLayer.layer = null;
    super.dispose();
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<Axis>('direction', direction))
      ..add(EnumProperty<WrapAlignment>('alignment', alignment))
      ..add(DoubleProperty('spacing', spacing))
      ..add(EnumProperty<WrapAlignment>('runAlignment', runAlignment))
      ..add(DoubleProperty('runSpacing', runSpacing))
      ..add(
        EnumProperty<WrapCrossAlignment>(
          'crossAxisAlignment',
          crossAxisAlignment,
        ),
      )
      ..add(
        EnumProperty<TextDirection>(
          'textDirection',
          textDirection,
          defaultValue: null,
        ),
      )
      ..add(
        EnumProperty<VerticalDirection>(
          'verticalDirection',
          verticalDirection,
          defaultValue: VerticalDirection.down,
        ),
      )
      ..add(IntProperty('maxLines', maxLines, ifNull: 'unlimited'));
  }
}
