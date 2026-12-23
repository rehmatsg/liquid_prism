import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart';

/// Which pane or panes [PrismTwoPane] displays when no fold separates them.
///
/// {@category Navigation & Chrome}
enum PrismTwoPanePriority {
  /// Displays both `startPane` and `endPane` split by `paneProportion`.
  both,

  /// Displays only `startPane` across the full available space.
  start,

  /// Displays only `endPane` across the full available space.
  end,
}

/// Which fold orientations [PrismTwoPane] splits its panes around.
///
/// {@category Navigation & Chrome}
enum PrismTwoPaneAllowedBounds {
  /// Splits across either a vertical (book) or horizontal (tabletop) fold.
  any,

  /// Splits only across a vertical fold (side-by-side book layout).
  vertical,

  /// Splits only across a horizontal fold (top-and-bottom tabletop layout).
  horizontal,

  /// Ignores physical folds and always lays out using `panePriority` and
  /// `paneProportion`.
  none,
}

/// Snapshot of a foldable display's hinge, posture, and active fold regions.
///
/// Combines `MediaQuery.displayFeaturesOf` (Android foldables and folds
/// published by [PrismSystemChrome]) with [PrismSystemChrome.of] on iOS.
///
/// {@category Navigation & Chrome}
@immutable
class PrismFoldInfo with Diagnosticable {
  /// Creates a foldable display snapshot.
  const new({this.hasHinge = false, this.posture, this.folds = const <Rect>[]});

  /// Resolves the current foldable state for [context].
  ///
  /// Subscribes [context] to `MediaQuery` and the nearest [PrismSystemChrome]
  /// or [PrismSystemChromeScope] when present. When [PrismSystemChrome] is not
  /// mounted above [context], wrap readers in [PrismFoldBuilder] to rebuild on
  /// iOS chrome changes.
  factory of(BuildContext context) {
    final folds = PrismSystemChrome.activeFoldsOf(context);
    final chrome = PrismSystemChrome.of(context);
    final features = MediaQuery.maybeDisplayFeaturesOf(context);
    var hasFeatureHinge = false;
    PrismFoldPosture? featurePosture;
    if (features != null) {
      for (final feature in features) {
        if (feature.type == DisplayFeatureType.hinge ||
            feature.type == DisplayFeatureType.fold) {
          hasFeatureHinge = true;
          final candidate = switch (feature.state) {
            DisplayFeatureState.postureHalfOpened =>
              PrismFoldPosture.partiallyOpen,
            DisplayFeatureState.postureFlat => PrismFoldPosture.fullyOpen,
            DisplayFeatureState.unknown => null,
          };
          if (candidate == PrismFoldPosture.partiallyOpen ||
              featurePosture == null) {
            featurePosture = candidate;
          }
        }
      }
    }
    return PrismFoldInfo(
      hasHinge: (chrome?.hasHinge ?? false) || hasFeatureHinge,
      posture: chrome?.posture ?? featurePosture,
      folds: folds,
    );
  }

  /// Live hinge angle in degrees, from 0 (closed) to 180 (flat), or null when
  /// the device reports no hinge angle.
  static ValueListenable<double?> get hingeAngle =>
      PrismSystemChrome.hingeAngle;

  /// Returns vertical folds in [folds] (taller than wide) that cross [area].
  static List<Rect> verticalFoldsAcross(List<Rect> folds, Rect area) =>
      PrismSystemChrome.verticalFoldsAcross(folds, area);

  /// Returns horizontal folds in [folds] (wider than tall) that cross [area].
  static List<Rect> horizontalFoldsAcross(List<Rect> folds, Rect area) => [
    for (final fold in folds)
      if (fold.width > fold.height && fold.overlaps(area)) fold,
  ];

  /// Whether the device reports a physical hinge or fold display feature.
  final bool hasHinge;

  /// Current hinge posture, or null when unknown or without a hinge.
  final PrismFoldPosture? posture;

  /// Active fold and hinge bounds in logical view coordinates.
  final List<Rect> folds;

  /// The primary active fold region, or null when no fold is active.
  Rect? get primaryFold {
    if (folds.isEmpty) return null;
    var best = folds.first;
    var bestSpan = best.width >= best.height ? best.width : best.height;
    for (final fold in folds.skip(1)) {
      final span = fold.width >= fold.height ? fold.width : fold.height;
      if (span > bestSpan) {
        best = fold;
        bestSpan = span;
      }
    }
    return best;
  }

  /// Axis of [primaryFold] (`Axis.vertical` for a book crease,
  /// `Axis.horizontal` for a tabletop crease), or null when no fold is active.
  Axis? get foldAxis {
    final fold = primaryFold;
    if (fold == null) return null;
    if (fold.height > fold.width) return Axis.vertical;
    if (fold.width > fold.height) return Axis.horizontal;
    return null;
  }

  /// Whether the hinge posture is [PrismFoldPosture.closed].
  bool get isFolded => posture == PrismFoldPosture.closed;

  /// Whether the device is half-opened (or reports an active fold with unknown
  /// posture).
  bool get isHalfOpened =>
      posture == PrismFoldPosture.partiallyOpen ||
      (posture == null && folds.isNotEmpty);

  /// Whether the device is in a horizontal half-opened (tabletop) posture.
  bool get isTabletop => foldAxis == Axis.horizontal && isHalfOpened;

  /// Whether the device is in a vertical half-opened (book) posture.
  bool get isBookMode => foldAxis == Axis.vertical && isHalfOpened;

  /// Returns a copy with specified fields replaced.
  PrismFoldInfo copyWith({
    bool? hasHinge,
    PrismFoldPosture? posture,
    List<Rect>? folds,
  }) => PrismFoldInfo(
    hasHinge: hasHinge ?? this.hasHinge,
    posture: posture ?? this.posture,
    folds: folds ?? this.folds,
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(FlagProperty('hasHinge', value: hasHinge, ifTrue: 'hasHinge'))
      ..add(
        EnumProperty<PrismFoldPosture>('posture', posture, defaultValue: null),
      )
      ..add(IterableProperty<Rect>('folds', folds, defaultValue: const []));
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismFoldInfo &&
          other.hasHinge == hasHinge &&
          other.posture == posture &&
          listEquals(other.folds, folds);

  @override
  int get hashCode => Object.hash(hasHinge, posture, Object.hashAll(folds));
}

/// Rebuilds when the device's fold posture or active fold regions change.
///
/// Works both when [PrismSystemChrome] is mounted at the app root and when
/// listening directly to [PrismSystemChrome.listenable] and `MediaQuery`.
///
/// {@category Navigation & Chrome}
class PrismFoldBuilder extends StatelessWidget {
  /// Creates a fold-aware builder widget.
  const new({super.key, required this.builder, this.child});

  /// Called whenever [PrismFoldInfo] changes.
  final Widget Function(BuildContext context, PrismFoldInfo info, Widget? child)
  builder;

  /// Optional fold-independent subtree passed through to [builder].
  final Widget? child;

  @override
  Widget build(BuildContext context) => SystemChromeScope.watch(
    context,
    (context, _) => builder(context, PrismFoldInfo.of(context), child),
  );
}

/// Rebuilds in response to continuous hinge angle updates (0° closed to 180°
/// flat) without rebuilding surrounding layout.
///
/// {@category Navigation & Chrome}
class PrismHingeAngleBuilder extends StatelessWidget {
  /// Creates a builder listening to [PrismFoldInfo.hingeAngle].
  const new({super.key, required this.builder, this.child});

  /// Called whenever the hinge angle in degrees changes; null when unavailable.
  final Widget Function(BuildContext context, double? angle, Widget? child)
  builder;

  /// Optional angle-independent subtree passed through to [builder].
  final Widget? child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<double?>(
    valueListenable: PrismFoldInfo.hingeAngle,
    builder: builder,
    child: child,
  );
}

/// Arranges two panes across a foldable display's hinge or splits a single
/// screen proportionally.
///
/// When an active fold matching [allowedBounds] divides the widget's bounds,
/// [startPane] and [endPane] automatically occupy the two sub-screens on either
/// side of the fold (overriding [panePriority], [paneProportion], and
/// [direction]). Inner `padding`, `viewPadding`, `viewInsets`, and the
/// separating fold itself are stripped from each pane's `MediaQuery` so nested
/// scaffolds, sheets, and dialogs stay scoped to their own sub-screen.
///
/// On uninterrupted screens, [panePriority] decides whether to display only
/// [startPane], only [endPane], or both panes split by [paneProportion] along
/// [direction]. Must receive bounded width and height constraints.
///
/// ```dart
/// PrismTwoPane(
///   startPane: const MasterList(),
///   endPane: const DetailView(),
///   paneProportion: 0.38,
///   panePriority: wide
///       ? PrismTwoPanePriority.both
///       : PrismTwoPanePriority.start,
/// )
/// ```
///
/// {@category Navigation & Chrome}
class PrismTwoPane extends StatefulWidget {
  /// Creates a fold-aware two-pane layout.
  const new({
    super.key,
    required this.startPane,
    required this.endPane,
    this.paneProportion = 0.5,
    this.panePriority = PrismTwoPanePriority.both,
    this.direction = Axis.horizontal,
    this.textDirection,
    this.verticalDirection = VerticalDirection.down,
    this.padding = EdgeInsets.zero,
    this.allowedBounds = PrismTwoPaneAllowedBounds.any,
    this.hingeChild,
  }) : assert(
         paneProportion >= 0 && paneProportion <= 1,
         'paneProportion must be between 0 and 1.',
       );

  /// Primary pane placed at the start (left in LTR, right in RTL, or top).
  final Widget startPane;

  /// Secondary pane placed at the end (right in LTR, left in RTL, or bottom).
  final Widget endPane;

  /// Fraction of available space given to [startPane] when no fold separates
  /// the panes and [panePriority] is [PrismTwoPanePriority.both].
  final double paneProportion;

  /// Which pane or panes appear when no physical fold divides the viewport.
  final PrismTwoPanePriority panePriority;

  /// Split axis used when no physical fold divides the viewport.
  final Axis direction;

  /// Horizontal layout direction; defaults to the ambient `Directionality`.
  final TextDirection? textDirection;

  /// Vertical ordering when panes are stacked vertically.
  final VerticalDirection verticalDirection;

  /// Outer inset applied around the layout; fold positions are adjusted into
  /// the padded coordinates.
  final EdgeInsets padding;

  /// Which physical fold orientations split the panes automatically.
  final PrismTwoPaneAllowedBounds allowedBounds;

  /// Optional widget rendered inside the physical hinge gap between panes.
  ///
  /// Only rendered when the separating fold has non-zero thickness along the
  /// split axis (physical hinges); omitted on zero-width creases.
  final Widget? hingeChild;

  @override
  State<PrismTwoPane> createState() => _PrismTwoPaneState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('paneProportion', paneProportion, defaultValue: 0.5))
      ..add(
        EnumProperty<PrismTwoPanePriority>(
          'panePriority',
          panePriority,
          defaultValue: PrismTwoPanePriority.both,
        ),
      )
      ..add(
        EnumProperty<Axis>(
          'direction',
          direction,
          defaultValue: Axis.horizontal,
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
      ..add(
        DiagnosticsProperty<EdgeInsets>(
          'padding',
          padding,
          defaultValue: EdgeInsets.zero,
        ),
      )
      ..add(
        EnumProperty<PrismTwoPaneAllowedBounds>(
          'allowedBounds',
          allowedBounds,
          defaultValue: PrismTwoPaneAllowedBounds.any,
        ),
      );
  }
}

class _PrismTwoPaneState extends State<PrismTwoPane> {
  static const _startKey = ValueKey<String>('prism-two-pane-start');
  static const _endKey = ValueKey<String>('prism-two-pane-end');
  static const _hingeKey = ValueKey<String>('prism-two-pane-hinge');

  Offset _globalOrigin = Offset.zero;
  bool _originCheckScheduled = false;

  void _scheduleOriginCheck() {
    if (_originCheckScheduled) return;
    _originCheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _originCheckScheduled = false;
      if (!mounted) return;
      final renderObject = context.findRenderObject();
      if (renderObject is! RenderBox || !renderObject.hasSize) return;
      final origin = renderObject.localToGlobal(Offset.zero);
      if (!origin.dx.isFinite || !origin.dy.isFinite) return;
      if ((origin - _globalOrigin).distance > 0.5) {
        setState(() => _globalOrigin = origin);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    _scheduleOriginCheck();
    final resolvedTextDirection =
        widget.textDirection ??
        Directionality.maybeOf(context) ??
        TextDirection.ltr;
    return PrismFoldBuilder(
      builder: (context, info, _) => Padding(
        padding: widget.padding,
        child: LayoutBuilder(
          builder: (context, constraints) {
            assert(
              constraints.hasBoundedWidth && constraints.hasBoundedHeight,
              'PrismTwoPane requires bounded width and height constraints.',
            );
            final size = constraints.biggest;
            final media = MediaQuery.maybeOf(context);
            final contentOrigin =
                _globalOrigin + Offset(widget.padding.left, widget.padding.top);
            final fold = _separatingFold(info.folds, contentOrigin, size);
            return fold == null
                ? _buildUnfolded(
                    media,
                    contentOrigin,
                    size,
                    resolvedTextDirection,
                  )
                : _split(
                    fold.global.height > fold.global.width
                        ? Axis.horizontal
                        : Axis.vertical,
                    media: media,
                    contentOrigin: contentOrigin,
                    size: size,
                    textDirection: resolvedTextDirection,
                    fold: fold,
                  );
          },
        ),
      ),
    );
  }

  ({Rect local, Rect global})? _separatingFold(
    List<Rect> folds,
    Offset contentOrigin,
    Size size,
  ) {
    if (widget.allowedBounds == PrismTwoPaneAllowedBounds.none ||
        folds.isEmpty ||
        size.isEmpty) {
      return null;
    }
    final area = contentOrigin & size;
    final allowVertical =
        widget.allowedBounds == PrismTwoPaneAllowedBounds.any ||
        widget.allowedBounds == PrismTwoPaneAllowedBounds.vertical;
    final allowHorizontal =
        widget.allowedBounds == PrismTwoPaneAllowedBounds.any ||
        widget.allowedBounds == PrismTwoPaneAllowedBounds.horizontal;

    if (allowVertical) {
      for (final fold in PrismFoldInfo.verticalFoldsAcross(folds, area)) {
        final left = fold.left - contentOrigin.dx;
        final right = fold.right - contentOrigin.dx;
        if (left > 0 && right < size.width) {
          return (
            local: Rect.fromLTRB(left, 0, right, size.height),
            global: fold,
          );
        }
      }
    }
    if (allowHorizontal) {
      for (final fold in PrismFoldInfo.horizontalFoldsAcross(folds, area)) {
        final top = fold.top - contentOrigin.dy;
        final bottom = fold.bottom - contentOrigin.dy;
        if (top > 0 && bottom < size.height) {
          return (
            local: Rect.fromLTRB(0, top, size.width, bottom),
            global: fold,
          );
        }
      }
    }
    return null;
  }

  Widget _buildUnfolded(
    MediaQueryData? media,
    Offset contentOrigin,
    Size size,
    TextDirection textDirection,
  ) {
    final proportion = switch (widget.panePriority) {
      PrismTwoPanePriority.start => 1.0,
      PrismTwoPanePriority.end => 0.0,
      PrismTwoPanePriority.both => widget.paneProportion,
    };
    if (proportion == 1) {
      return SizedBox.fromSize(
        key: _startKey,
        size: size,
        child: widget.startPane,
      );
    }
    if (proportion == 0) {
      return SizedBox.fromSize(key: _endKey, size: size, child: widget.endPane);
    }
    return _split(
      widget.direction,
      media: media,
      contentOrigin: contentOrigin,
      size: size,
      textDirection: textDirection,
    );
  }

  /// Lays the panes out along [axis], on either side of [fold], or in
  /// [PrismTwoPane.paneProportion] without one.
  Widget _split(
    Axis axis, {
    required MediaQueryData? media,
    required Offset contentOrigin,
    required Size size,
    required TextDirection textDirection,
    ({Rect local, Rect global})? fold,
  }) {
    final horizontal = axis == Axis.horizontal;
    final endFirst = horizontal
        ? textDirection == TextDirection.rtl
        : widget.verticalDirection == VerticalDirection.up;
    final extent = horizontal ? size.width : size.height;
    final double first;
    final double second;
    final double last;
    if (fold case (:final local, global: _)) {
      first = horizontal ? local.left : local.top;
      second = horizontal ? local.right : local.bottom;
      last = extent - second;
    } else {
      final start = extent * widget.paneProportion;
      final end = extent - start;
      first = second = endFirst ? end : start;
      last = endFirst ? start : end;
    }
    Size sized(double along) =>
        horizontal ? Size(along, size.height) : Size(size.width, along);
    Widget pane({required bool leading}) {
      final start = leading != endFirst;
      final paneSize = sized(leading ? first : last);
      final offset = leading ? 0.0 : second;
      return SizedBox.fromSize(
        key: start ? _startKey : _endKey,
        size: paneSize,
        child: _scopePane(
          media: media,
          paneGlobal:
              contentOrigin +
                  (horizontal ? Offset(offset, 0) : Offset(0, offset)) &
              paneSize,
          excludedFold: fold?.global,
          removeLeft: horizontal && !leading,
          removeTop: !horizontal && !leading,
          removeRight: horizontal && leading,
          removeBottom: !horizontal && leading,
          child: start ? widget.startPane : widget.endPane,
        ),
      );
    }

    return Flex(
      direction: axis,
      textDirection: TextDirection.ltr,
      children: [
        pane(leading: true),
        if (second > first)
          SizedBox.fromSize(
            key: _hingeKey,
            size: sized(second - first),
            child: widget.hingeChild,
          ),
        pane(leading: false),
      ],
    );
  }

  Widget _scopePane({
    required MediaQueryData? media,
    required Rect paneGlobal,
    required Widget child,
    Rect? excludedFold,
    bool removeLeft = false,
    bool removeTop = false,
    bool removeRight = false,
    bool removeBottom = false,
  }) {
    var result = child;
    final chromeScope = PrismSystemChrome.scopeOf(context);
    final chrome = chromeScope?.chrome;
    if (excludedFold != null && chrome != null && chrome.divisions.isNotEmpty) {
      final remaining = [
        for (final division in chrome.divisions)
          if (!prismSameFold(division.frame, excludedFold) &&
              division.frame.overlaps(paneGlobal))
            division,
      ];
      if (remaining.length != chrome.divisions.length) {
        result = SystemChromeScope(
          chrome: PrismSystemChromeData(
            verticalBarEdge: chrome.verticalBarEdge,
            verticalBarBehavior: chrome.verticalBarBehavior,
            horizontalSizeClass: chrome.horizontalSizeClass,
            verticalSizeClass: chrome.verticalSizeClass,
            occlusions: chrome.occlusions,
            divisions: remaining,
            hasHinge: chrome.hasHinge,
            posture: chrome.posture,
            layoutMargins: chrome.layoutMargins,
          ),
          displayCornerRadius: chromeScope?.displayCornerRadius,
          isolated: chromeScope?.isolated ?? false,
          child: result,
        );
      }
    }
    if (media == null) return result;
    var scoped = media
        .removeViewPadding(
          removeLeft: removeLeft,
          removeTop: removeTop,
          removeRight: removeRight,
          removeBottom: removeBottom,
        )
        .removeViewInsets(
          removeLeft: removeLeft,
          removeTop: removeTop,
          removeRight: removeRight,
          removeBottom: removeBottom,
        );
    if (excludedFold != null && scoped.displayFeatures.isNotEmpty) {
      scoped = scoped.copyWith(
        displayFeatures: <DisplayFeature>[
          for (final feature in scoped.displayFeatures)
            if (!prismSameFold(feature.bounds, excludedFold) &&
                feature.bounds.overlaps(paneGlobal))
              feature,
        ],
      );
    }
    return MediaQuery(data: scoped, child: result);
  }
}
