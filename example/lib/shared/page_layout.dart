import 'dart:math' as math;
import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/widgets.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/shared/design.dart';

/// How a page's content column fills its pane.
enum PageColumn {
  /// The whole pane, in line with a leading title: lists, forms and settings.
  fill,

  /// A column no wider than [Space.readable], centred under a centred title:
  /// a conversation and its details.
  readable,
}

/// Where a page lays out its content, in the coordinates of the box the
/// page's scaffold fills.
///
/// Every screen resolves its content area here, so wide windows, side chrome
/// and a half-open hinge are handled the same way everywhere.
@immutable
class PageLayout {
  const new _({
    required this.size,
    required this.bounds,
    required this.pane,
    required this.column,
    required this.verticalHinge,
    required this.horizontalHinge,
  });

  /// Resolves the layout of a page filling [size], clear of [insets], with
  /// a hinge taken from [displayFeatures].
  factory resolve({
    required Size size,
    required EdgeInsets insets,
    List<DisplayFeature> displayFeatures = const [],
    TextDirection textDirection = TextDirection.ltr,
    PageColumn column = PageColumn.fill,
  }) {
    final bounds = Rect.fromLTRB(
      insets.left,
      insets.top,
      math.max(insets.left, size.width - insets.right),
      math.max(insets.top, size.height - insets.bottom),
    );
    final verticalHinge = _hinge(displayFeatures, Axis.vertical);
    final pane = verticalHinge == null
        ? bounds
        : _beside(bounds, verticalHinge, textDirection);
    final width = switch (column) {
      PageColumn.fill => pane.width,
      PageColumn.readable => math.min(pane.width, Space.readable),
    };
    return PageLayout._(
      size: size,
      bounds: bounds,
      pane: pane,
      column: Rect.fromLTWH(
        pane.left + (pane.width - width) / 2,
        pane.top,
        width,
        pane.height,
      ),
      verticalHinge: verticalHinge,
      horizontalHinge: _hinge(displayFeatures, Axis.horizontal),
    );
  }

  /// Resolves the layout of the page around [context], which fills [size].
  ///
  /// Gives the same horizontal geometry above a [PrismScaffold] as inside
  /// its body: the side clearance is the scaffold's rail, or inside the body
  /// whatever the scaffold reports there, such as a sidebar.
  factory of(
    BuildContext context,
    Size size, {
    PageColumn column = PageColumn.fill,
  }) {
    final padding = MediaQuery.paddingOf(context);
    final chrome = PrismScaffold.contentInsetsOf(context);
    return PageLayout.resolve(
      size: size,
      insets: EdgeInsets.fromLTRB(
        math.max(padding.left, chrome.left),
        padding.top,
        math.max(padding.right, chrome.right),
        padding.bottom,
      ),
      displayFeatures: MediaQuery.displayFeaturesOf(context),
      textDirection: Directionality.of(context),
      column: column,
    );
  }

  /// The box the page fills.
  final Size size;

  /// The part of [size] clear of the safe area and side chrome.
  final Rect bounds;

  /// The part of [bounds] on one side of a vertical hinge: the wider side,
  /// or the leading one when both are as wide.
  final Rect pane;

  /// The column content lines up in, inside [pane].
  final Rect column;

  /// An active hinge running top to bottom, if any.
  final Rect? verticalHinge;

  /// An active hinge running side to side, if any.
  final Rect? horizontalHinge;

  /// The space beside [column], from each side of [size].
  EdgeInsets get columnMargins =>
      EdgeInsets.only(left: column.left, right: size.width - column.right);

  static Rect? _hinge(List<DisplayFeature> features, Axis axis) {
    for (final feature in features) {
      final bounds = feature.bounds;
      final vertical = bounds.height > bounds.width;
      if ((feature.type == DisplayFeatureType.hinge ||
              feature.state == DisplayFeatureState.postureHalfOpened) &&
          vertical == (axis == Axis.vertical)) {
        return bounds;
      }
    }
    return null;
  }

  static Rect _beside(Rect bounds, Rect hinge, TextDirection direction) {
    if (hinge.right <= bounds.left || hinge.left >= bounds.right) return bounds;
    final left = Rect.fromLTRB(
      bounds.left,
      bounds.top,
      math.max(bounds.left, hinge.left),
      bounds.bottom,
    );
    final right = Rect.fromLTRB(
      math.min(bounds.right, hinge.right),
      bounds.top,
      bounds.right,
      bounds.bottom,
    );
    if ((left.width - right.width).abs() < 1) {
      return direction == TextDirection.ltr ? left : right;
    }
    return left.width > right.width ? left : right;
  }

  @override
  bool operator ==(Object other) =>
      other is PageLayout &&
      other.size == size &&
      other.bounds == bounds &&
      other.pane == pane &&
      other.column == column &&
      other.verticalHinge == verticalHinge &&
      other.horizontalHinge == horizontalHinge;

  @override
  int get hashCode =>
      Object.hash(size, bounds, pane, column, verticalHinge, horizontalHinge);

  @override
  String toString() => 'PageLayout(pane: $pane, column: $column)';
}

/// Lays out [slivers] in the page column of a scroll view as wide as the
/// page.
///
/// Inside `PrismScaffold.slivers`, wrap it in a [PrismSliverEdgeToEdge] so it
/// spans the page. The slivers see no side padding: the column consumed it.
class SliverPageColumn extends StatelessWidget {
  /// Creates the column of [slivers].
  const new({
    super.key,
    required this.slivers,
    this.column = PageColumn.fill,
    this.layout,
  });

  /// The content.
  final List<Widget> slivers;

  /// How the column fills its pane, when [layout] is null.
  final PageColumn column;

  /// A layout the page already resolved; resolved here when null.
  final PageLayout? layout;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
    builder: (context, constraints) {
      final resolved =
          layout ??
          PageLayout.of(
            context,
            Size(
              constraints.crossAxisExtent,
              MediaQuery.sizeOf(context).height,
            ),
            column: column,
          );
      return SliverPadding(
        padding: resolved.columnMargins,
        sliver: MediaQuery.removePadding(
          context: context,
          removeLeft: true,
          removeRight: true,
          child: SliverMainAxisGroup(slivers: slivers),
        ),
      );
    },
  );
}

/// The scroll view of a scaffold body: its slivers in the page column,
/// clear of the bars, and scrollable when short so pull to refresh works.
class PageScrollView extends StatelessWidget {
  /// Creates a page scroll view of [slivers].
  const new({
    super.key,
    required this.slivers,
    this.controller,
    this.column = PageColumn.fill,
  });

  /// The page content.
  final List<Widget> slivers;

  /// The page's scroll controller, which keeps its offset across tabs.
  final ScrollController? controller;

  /// How the content column fills its pane.
  final PageColumn column;

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    return CustomScrollView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.only(
            top: insets.top,
            bottom: insets.bottom + Space.xl,
          ),
          sliver: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            removeBottom: true,
            child: SliverPageColumn(column: column, slivers: slivers),
          ),
        ),
      ],
    );
  }
}
