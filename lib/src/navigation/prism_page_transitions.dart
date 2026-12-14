// Adapted from Flutter's Cupertino route transitions (BSD-3-Clause).
// Copyright 2014 The Flutter Authors. See LICENSES/flutter-BSD-3-Clause.txt.

import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:liquid_prism/src/navigation/prism_page_transition_style.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';
import 'package:material_ui/material_ui.dart'
    show
        MaterialRouteTransitionMixin,
        PageTransitionsBuilder,
        PageTransitionsTheme,
        PredictiveBackPageTransitionsBuilder,
        Theme;

const Color _kCupertinoBarrierColor = Color(0x18000000);
const double _kMinFlingVelocity = 1;
const Duration _kDroppedSwipePageAnimationDuration = Duration(
  milliseconds: 350,
);
const Duration _kAndroidTransitionDuration = Duration(milliseconds: 300);

final Animatable<Offset> _kRightMiddleTween = Tween<Offset>(
  begin: const Offset(1, 0),
  end: Offset.zero,
);

final Animatable<Offset> _kMiddleLeftTween = Tween<Offset>(
  begin: Offset.zero,
  end: const Offset(-1.0 / 3.0, 0),
);

bool _isSquare(BorderRadius radius) =>
    radius.topLeft.x <= 0 &&
    radius.topLeft.y <= 0 &&
    radius.topRight.x <= 0 &&
    radius.topRight.y <= 0 &&
    radius.bottomLeft.x <= 0 &&
    radius.bottomLeft.y <= 0 &&
    radius.bottomRight.x <= 0 &&
    radius.bottomRight.y <= 0;

AnimationController? _controllerOf(Animation<double>? animation) =>
    switch (animation) {
      final AnimationController controller => controller,
      ProxyAnimation(:final parent) => _controllerOf(parent),
      CurvedAnimation(:final parent) => _controllerOf(parent),
      _ => null,
    };

/// Overrides the corner radius that descendant page transitions clip to.
///
/// Wrap a nested [Navigator] (for example, inside a modal sheet or split pane)
/// so pages pushed inside it round to the container's corners instead of the
/// physical display corners or an enclosing app-wide
/// `PrismThemeData.pageTransition.cornerRadius`. Physical display radius
/// queries such as [PrismSystemChrome.displayCornerRadiusOf] remain unaffected.
///
/// {@category Navigation & Chrome}
class PrismPageCornerRadiusScope extends StatelessWidget {
  /// Rounds descendant page transitions to [radius].
  const new({super.key, required this.radius, required this.child});

  /// Corner radius applied to transitioning pages in this subtree.
  final BorderRadius radius;

  /// Subtree whose page transitions clip to [radius].
  final Widget child;

  /// Returns the nearest overriding transition radius above [context], or null.
  static BorderRadius? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<_PrismPageCornerRadiusInherited>()
      ?.radius;

  @override
  Widget build(BuildContext context) =>
      _PrismPageCornerRadiusInherited(radius: radius, child: child);

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<BorderRadius>('radius', radius));
  }
}

class _PrismPageCornerRadiusInherited extends InheritedWidget {
  const new({required this.radius, required super.child});

  final BorderRadius radius;

  @override
  bool updateShouldNotify(_PrismPageCornerRadiusInherited oldWidget) =>
      oldWidget.radius != radius;
}

/// Clips a transitioning page to a rounded superellipse and casts a soft card
/// shadow while the route is displaced.
///
/// Keeps the widget tree structure constant at all times so stateful children
/// are never unmounted or reparented when a transition starts or settles. At
/// rest, painting delegates directly to [child] with no clip layer or shadow
/// cost, allowing covering routes such as sheets to own the covered page
/// through `delegatedTransition`.
///
/// Use this widget directly when building custom transitions with
/// `PageRouteBuilder`, `WidgetsApp`, or declarative router
/// `CustomTransitionPage` builders.
///
/// {@category Primitives}
class PrismPageCornerClip extends StatelessWidget {
  /// Creates a conditional display-corner clip around [child].
  const new({
    super.key,
    required this.animation,
    required this.secondaryAnimation,
    required this.child,
    this.leadingOnly,
    this.clipOnSecondary = true,
    this.style,
  });

  /// Primary push/pop animation of the route (1.0 when settled on top).
  final Animation<double> animation;

  /// Secondary animation driven when another route covers this one.
  final Animation<double> secondaryAnimation;

  /// Whether only the leading corners round (left in LTR, right in RTL).
  ///
  /// When null, falls back to [PrismPageTransitionStyle.leadingCornersOnly] and
  /// defaults to false.
  final bool? leadingOnly;

  /// Whether this clip also activates when [secondaryAnimation] is above 0.
  ///
  /// Defaults to true. Horizontal iOS slides pass false so the covered page
  /// sliding off the leading edge avoids redundant clipping and shadow paint.
  final bool clipOnSecondary;

  /// Optional style overrides merged over `PrismThemeData.pageTransition`.
  final PrismPageTransitionStyle? style;

  /// Page subtree to clip while mid-transition.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final themeStyle = PrismTheme.maybeOf(context)?.pageTransition;
    final resolved = (themeStyle ?? const PrismPageTransitionStyle()).merge(
      style,
    );
    final explicitRadius =
        style?.cornerRadius ??
        PrismPageCornerRadiusScope.maybeOf(context) ??
        themeStyle?.cornerRadius;
    final chromeScope = explicitRadius == null
        ? PrismSystemChrome.scopeOf(context)
        : null;
    final clipLeadingOnly = leadingOnly ?? resolved.leadingCornersOnly ?? false;
    final textDirection = clipLeadingOnly
        ? (Directionality.maybeOf(context) ?? TextDirection.ltr)
        : TextDirection.ltr;
    final shadows = resolved.shadows ?? PrismPageTransitionStyle.defaultShadows;

    return _PrismPageCornerClipRenderWidget(
      animation: animation,
      secondaryAnimation: secondaryAnimation,
      liveCornerRadius: explicitRadius == null && chromeScope == null
          ? PrismSystemChrome.displayCornerRadius
          : null,
      fixedRadius: explicitRadius ?? chromeScope?.displayCornerRadius,
      fallbackRadius: resolved.fallbackCornerRadius,
      leadingOnly: clipLeadingOnly,
      clipOnSecondary: clipOnSecondary,
      textDirection: textDirection,
      shadows: shadows,
      child: child,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<Animation<double>>('animation', animation))
      ..add(
        DiagnosticsProperty<Animation<double>>(
          'secondaryAnimation',
          secondaryAnimation,
        ),
      )
      ..add(
        DiagnosticsProperty<bool>(
          'leadingOnly',
          leadingOnly,
          defaultValue: null,
        ),
      )
      ..add(
        FlagProperty(
          'clipOnSecondary',
          value: clipOnSecondary,
          ifFalse: 'primary only',
        ),
      )
      ..add(
        DiagnosticsProperty<PrismPageTransitionStyle>(
          'style',
          style,
          defaultValue: null,
        ),
      );
  }
}

class _PrismPageCornerClipRenderWidget extends SingleChildRenderObjectWidget {
  const new({
    required this.animation,
    required this.secondaryAnimation,
    required this.liveCornerRadius,
    required this.fixedRadius,
    required this.fallbackRadius,
    required this.leadingOnly,
    required this.clipOnSecondary,
    required this.textDirection,
    required this.shadows,
    required super.child,
  });

  final Animation<double> animation;
  final Animation<double> secondaryAnimation;
  final ValueListenable<BorderRadius?>? liveCornerRadius;
  final BorderRadius? fixedRadius;
  final BorderRadius? fallbackRadius;
  final bool leadingOnly;
  final bool clipOnSecondary;
  final TextDirection textDirection;
  final List<BoxShadow> shadows;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderPrismPageCornerClip((
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        liveCornerRadius: liveCornerRadius,
        fixedRadius: fixedRadius,
        fallbackRadius: fallbackRadius,
        leadingOnly: leadingOnly,
        clipOnSecondary: clipOnSecondary,
        textDirection: textDirection,
        shadows: shadows,
      ));

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderPrismPageCornerClip renderObject,
  ) {
    renderObject.update((
      animation: animation,
      secondaryAnimation: secondaryAnimation,
      liveCornerRadius: liveCornerRadius,
      fixedRadius: fixedRadius,
      fallbackRadius: fallbackRadius,
      leadingOnly: leadingOnly,
      clipOnSecondary: clipOnSecondary,
      textDirection: textDirection,
      shadows: shadows,
    ));
  }
}

typedef _ClipConfig = ({
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  ValueListenable<BorderRadius?>? liveCornerRadius,
  BorderRadius? fixedRadius,
  BorderRadius? fallbackRadius,
  bool leadingOnly,
  bool clipOnSecondary,
  TextDirection textDirection,
  List<BoxShadow> shadows,
});

class _RenderPrismPageCornerClip extends RenderProxyBox {
  new(_ClipConfig config)
    : _animation = config.animation,
      _secondaryAnimation = config.secondaryAnimation,
      _liveCornerRadius = config.liveCornerRadius,
      _fixedRadius = config.fixedRadius,
      _fallbackRadius = config.fallbackRadius,
      _leadingOnly = config.leadingOnly,
      _clipOnSecondary = config.clipOnSecondary,
      _textDirection = config.textDirection,
      _shadows = config.shadows;

  Animation<double> _animation;
  Animation<double> _secondaryAnimation;
  ValueListenable<BorderRadius?>? _liveCornerRadius;
  BorderRadius? _fixedRadius;
  BorderRadius? _fallbackRadius;
  bool _leadingOnly;
  bool _clipOnSecondary;
  TextDirection _textDirection;
  List<BoxShadow> _shadows;

  void update(_ClipConfig config) {
    var dirty = false;
    if (!identical(_animation, config.animation)) {
      if (attached) _animation.removeListener(markNeedsPaint);
      _animation = config.animation;
      if (attached) _animation.addListener(markNeedsPaint);
      dirty = true;
    }
    if (!identical(_secondaryAnimation, config.secondaryAnimation) ||
        _clipOnSecondary != config.clipOnSecondary) {
      if (attached && _clipOnSecondary) {
        _secondaryAnimation.removeListener(markNeedsPaint);
      }
      _secondaryAnimation = config.secondaryAnimation;
      _clipOnSecondary = config.clipOnSecondary;
      if (attached && _clipOnSecondary) {
        _secondaryAnimation.addListener(markNeedsPaint);
      }
      dirty = true;
    }
    if (!identical(_liveCornerRadius, config.liveCornerRadius)) {
      if (attached) _liveCornerRadius?.removeListener(markNeedsPaint);
      _liveCornerRadius = config.liveCornerRadius;
      if (attached) _liveCornerRadius?.addListener(markNeedsPaint);
      dirty = true;
    }
    if (_fixedRadius != config.fixedRadius) {
      _fixedRadius = config.fixedRadius;
      dirty = true;
    }
    if (_fallbackRadius != config.fallbackRadius) {
      _fallbackRadius = config.fallbackRadius;
      dirty = true;
    }
    if (_leadingOnly != config.leadingOnly) {
      _leadingOnly = config.leadingOnly;
      dirty = true;
    }
    if (_textDirection != config.textDirection) {
      _textDirection = config.textDirection;
      dirty = true;
    }
    if (!listEquals(_shadows, config.shadows)) {
      _shadows = config.shadows;
      _clearShadowPainter();
      dirty = true;
    }
    if (dirty) markNeedsPaint();
  }

  BoxPainter? _shadowPainter;
  BorderRadius? _shadowPainterRadius;

  void _clearShadowPainter() {
    _shadowPainter?.dispose();
    _shadowPainter = null;
    _shadowPainterRadius = null;
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _animation.addListener(markNeedsPaint);
    if (_clipOnSecondary) _secondaryAnimation.addListener(markNeedsPaint);
    _liveCornerRadius?.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _animation.removeListener(markNeedsPaint);
    if (_clipOnSecondary) _secondaryAnimation.removeListener(markNeedsPaint);
    _liveCornerRadius?.removeListener(markNeedsPaint);
    _clearShadowPainter();
    super.detach();
  }

  @override
  void dispose() {
    _clearShadowPainter();
    super.dispose();
  }

  BorderRadius? get activeCornerRadius {
    final displaced =
        _animation.value < 1.0 ||
        (_clipOnSecondary && _secondaryAnimation.value > 0);
    if (!displaced) return null;
    final raw =
        (_liveCornerRadius != null ? _liveCornerRadius!.value : _fixedRadius) ??
        _fallbackRadius;
    if (raw == null || _isSquare(raw)) return null;
    final radius = _leadingOnly
        ? switch (_textDirection) {
            TextDirection.rtl => raw.copyWith(
              topLeft: Radius.zero,
              bottomLeft: Radius.zero,
            ),
            TextDirection.ltr => raw.copyWith(
              topRight: Radius.zero,
              bottomRight: Radius.zero,
            ),
          }
        : raw;
    return _isSquare(radius) ? null : radius;
  }

  bool get hasActiveShadow => activeCornerRadius != null && _shadows.isNotEmpty;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    final radius = activeCornerRadius;
    if (radius != null) {
      final rsuperellipse = RSuperellipse.fromRectAndCorners(
        Offset.zero & size,
        topLeft: radius.topLeft,
        topRight: radius.topRight,
        bottomLeft: radius.bottomLeft,
        bottomRight: radius.bottomRight,
      );
      if (!rsuperellipse.contains(position)) return false;
    }
    return super.hitTest(result, position: position);
  }

  @override
  Rect? describeApproximatePaintClip(RenderObject child) =>
      activeCornerRadius != null ? Offset.zero & size : null;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) {
      layer = null;
      return;
    }
    final radius = activeCornerRadius;
    if (radius == null) {
      layer = null;
      super.paint(context, offset);
      return;
    }
    final bounds = Offset.zero & size;
    if (_shadows.isNotEmpty) {
      if (_shadowPainter == null || _shadowPainterRadius != radius) {
        _clearShadowPainter();
        _shadowPainterRadius = radius;
        _shadowPainter = ShapeDecoration(
          shape: RoundedSuperellipseBorder(borderRadius: radius),
          shadows: _shadows,
        ).createBoxPainter(markNeedsPaint);
      }
      _shadowPainter!.paint(
        context.canvas,
        offset,
        ImageConfiguration(size: size, textDirection: _textDirection),
      );
    }
    final rsuperellipse = RSuperellipse.fromRectAndCorners(
      bounds,
      topLeft: radius.topLeft,
      topRight: radius.topRight,
      bottomLeft: radius.bottomLeft,
      bottomRight: radius.bottomRight,
    );
    layer = context.pushClipRSuperellipse(
      needsCompositing,
      offset,
      bounds,
      rsuperellipse,
      super.paint,
      oldLayer: layer as ClipRSuperellipseLayer?,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<BorderRadius>(
          'activeCornerRadius',
          activeCornerRadius,
          defaultValue: null,
        ),
      )
      ..add(
        FlagProperty(
          'hasActiveShadow',
          value: hasActiveShadow,
          ifTrue: 'hasActiveShadow',
        ),
      );
  }
}

/// Shadow-free iOS page transition with superellipse display-corner clipping,
/// soft card elevation shadow, parallax, and interactive edge back-swipe.
///
/// Mirrors Flutter's `CupertinoPageTransitionsBuilder` without its built-in
/// leading-edge shadow so only the rounded-card shadow paints during swipes.
/// Horizontal slides round leading corners only by default; fullscreen dialogs
/// rise from the bottom and round all four corners.
///
/// {@category Navigation & Chrome}
@immutable
class PrismCupertinoPageTransitionsBuilder extends PageTransitionsBuilder
    with Diagnosticable {
  /// Creates an iOS-style page transition builder with optional [style].
  const new({this.style});

  /// Visual and gesture overrides merged over `PrismThemeData.pageTransition`.
  final PrismPageTransitionStyle? style;

  @override
  Duration get transitionDuration =>
      CupertinoRouteTransitionMixin.kTransitionDuration;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      CupertinoPageTransition.delegatedTransition;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final resolved = PrismPageTransitionStyle.resolve(context, style);
    final clipped = PrismPageCornerClip(
      animation: animation,
      secondaryAnimation: secondaryAnimation,
      leadingOnly:
          !route.fullscreenDialog && (resolved.leadingCornersOnly ?? true),
      clipOnSecondary: false,
      style: style,
      child: child,
    );
    final linearTransition = route.popGestureInProgress;
    if (route.fullscreenDialog) {
      return CupertinoFullscreenDialogTransition(
        primaryRouteAnimation: animation,
        secondaryRouteAnimation: secondaryAnimation,
        linearTransition: linearTransition,
        child: clipped,
      );
    }
    return _PrismCupertinoSlideTransition(
      primaryRouteAnimation: animation,
      secondaryRouteAnimation: secondaryAnimation,
      linearTransition: linearTransition,
      child: _PrismBackGestureDetector<T>(
        enabledCallback: () =>
            route.popGestureEnabled &&
            route.navigator != null &&
            _controllerOf(route.animation) != null,
        onStartPopGesture: () => _startPopGesture<T>(route),
        backGestureWidth:
            resolved.backGestureWidth ??
            PrismPageTransitionStyle.defaultBackGestureWidth,
        child: clipped,
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(
      DiagnosticsProperty<PrismPageTransitionStyle>(
        'style',
        style,
        defaultValue: null,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismCupertinoPageTransitionsBuilder && other.style == style;

  @override
  int get hashCode => style.hashCode;
}

/// Wraps another [PageTransitionsBuilder] with display-corner superellipse
/// clipping and card shadow.
///
/// The clip wraps the transitioning page *before* passing it to [base], so the
/// rounded corners move with the platform animation (for example, Android's
/// `PredictiveBackPageTransitionsBuilder`).
///
/// {@category Navigation & Chrome}
@immutable
class PrismPageTransitionsBuilder extends PageTransitionsBuilder
    with Diagnosticable {
  /// Creates a corner-clipping decorator around [base].
  const new(this.base, {this.leadingOnly, this.style});

  /// Platform or custom transition builder executed around the clipped page.
  final PageTransitionsBuilder base;

  /// Optional leading-only override; set to false to always round all corners
  /// even when `PrismThemeData.pageTransition.leadingCornersOnly` is true.
  final bool? leadingOnly;

  /// Visual overrides merged over `PrismThemeData.pageTransition`.
  final PrismPageTransitionStyle? style;

  @override
  Duration get transitionDuration => base.transitionDuration;

  @override
  Duration get reverseTransitionDuration => base.reverseTransitionDuration;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      base.delegatedTransition;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => base.buildTransitions<T>(
    route,
    context,
    animation,
    secondaryAnimation,
    PrismPageCornerClip(
      animation: animation,
      secondaryAnimation: secondaryAnimation,
      leadingOnly: leadingOnly,
      style: style,
      child: child,
    ),
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<PageTransitionsBuilder>('base', base))
      ..add(
        DiagnosticsProperty<bool>(
          'leadingOnly',
          leadingOnly,
          defaultValue: null,
        ),
      )
      ..add(
        DiagnosticsProperty<PrismPageTransitionStyle>(
          'style',
          style,
          defaultValue: null,
        ),
      );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrismPageTransitionsBuilder &&
          other.base == base &&
          other.leadingOnly == leadingOnly &&
          other.style == style;

  @override
  int get hashCode => Object.hash(base, leadingOnly, style);
}

/// Convenience constructors for Material `PageTransitionsTheme` integration.
///
/// Install [defaultTheme] or [theme] on `ThemeData.pageTransitionsTheme` (on
/// both `theme` and `darkTheme` when a `MaterialApp` provides both) so every
/// `MaterialPageRoute`, `MaterialPage`, and declarative router route built on
/// `MaterialApp` receives display-corner transitions automatically.
///
/// ```dart
/// MaterialApp(
///   theme: ThemeData(
///     pageTransitionsTheme: PrismPageTransitions.defaultTheme,
///   ),
///   darkTheme: ThemeData.dark().copyWith(
///     pageTransitionsTheme: PrismPageTransitions.defaultTheme,
///   ),
///   home: const HomePage(),
/// )
/// ```
///
/// {@category Navigation & Chrome}
abstract final class PrismPageTransitions {
  /// Default `PageTransitionsTheme` for iOS, macOS, and Android.
  ///
  /// Uses [PrismCupertinoPageTransitionsBuilder] on iOS and macOS, and wraps
  /// `PredictiveBackPageTransitionsBuilder` in [PrismPageTransitionsBuilder] on
  /// Android with all four corners rounded. Other platforms fall back to
  /// Flutter's defaults.
  static const PageTransitionsTheme defaultTheme = PageTransitionsTheme(
    builders: <TargetPlatform, PageTransitionsBuilder>{
      TargetPlatform.iOS: PrismCupertinoPageTransitionsBuilder(),
      TargetPlatform.macOS: PrismCupertinoPageTransitionsBuilder(),
      TargetPlatform.android: PrismPageTransitionsBuilder(
        PredictiveBackPageTransitionsBuilder(),
        leadingOnly: false,
      ),
    },
  );

  /// Creates a `PageTransitionsTheme` with optional [style] and per-platform
  /// [builders] overrides.
  static PageTransitionsTheme theme({
    PrismPageTransitionStyle? style,
    Map<TargetPlatform, PageTransitionsBuilder>? builders,
  }) => PageTransitionsTheme(
    builders: <TargetPlatform, PageTransitionsBuilder>{
      TargetPlatform.iOS: PrismCupertinoPageTransitionsBuilder(style: style),
      TargetPlatform.macOS: PrismCupertinoPageTransitionsBuilder(style: style),
      TargetPlatform.android: PrismPageTransitionsBuilder(
        const PredictiveBackPageTransitionsBuilder(),
        leadingOnly: false,
        style: style,
      ),
      ...?builders,
    },
  );
}

/// A mixin that applies Liquid Prism's display-corner page transitions to any
/// [PageRoute].
///
/// Use this mixin to build custom routes compatible with `CupertinoApp`,
/// `MaterialApp`, `WidgetsApp`, and any Navigator 2.0 router. For standard
/// usage, prefer [PrismPageRoute] or [PrismPage].
///
/// {@category Primitives}
mixin PrismRouteTransitionMixin<T> on PageRoute<T> {
  /// Builds the primary contents of the route.
  @protected
  Widget buildContent(BuildContext context);

  /// Optional title string for this route, used by `PrismBackButton` history.
  String? get title;

  /// Whether this route introduces a route scope in the semantics tree.
  bool get includeRouteSemantics => true;

  /// Optional transition style merged over `PrismThemeData.pageTransition`.
  PrismPageTransitionStyle? get style => null;

  /// Whether Android uses `PredictiveBackPageTransitionsBuilder` instead of the
  /// Cupertino horizontal slide transition.
  ///
  /// Defaults to false so routes act as a drop-in replacement for
  /// `CupertinoPageRoute` across platforms; set to true for platform-adaptive
  /// Android predictive back.
  bool get adaptive => false;

  TargetPlatform get _resolvedPlatform =>
      navigator != null && navigator!.mounted
      ? Theme.of(navigator!.context).platform
      : defaultTargetPlatform;

  bool get _useAndroidTransition =>
      adaptive && _resolvedPlatform == TargetPlatform.android;

  @override
  Duration get transitionDuration => _useAndroidTransition
      ? _kAndroidTransitionDuration
      : CupertinoRouteTransitionMixin.kTransitionDuration;

  @override
  Color? get barrierColor => fullscreenDialog || _useAndroidTransition
      ? null
      : _kCupertinoBarrierColor;

  @override
  String? get barrierLabel => null;

  @override
  DelegatedTransitionBuilder? get delegatedTransition => _useAndroidTransition
      ? const PredictiveBackPageTransitionsBuilder().delegatedTransition
      : CupertinoPageTransition.delegatedTransition;

  @override
  bool canTransitionTo(TransitionRoute<dynamic> nextRoute) {
    final nextIsNotFullscreen =
        nextRoute is! PageRoute || !nextRoute.fullscreenDialog;
    final nextHasDelegated =
        nextRoute is ModalRoute && nextRoute.delegatedTransition != null;
    return nextIsNotFullscreen &&
        (nextRoute is PrismRouteTransitionMixin ||
            nextRoute is CupertinoRouteTransitionMixin ||
            nextRoute is MaterialRouteTransitionMixin ||
            nextHasDelegated);
  }

  @override
  bool canTransitionFrom(TransitionRoute<dynamic> previousRoute) =>
      previousRoute is PageRoute && !fullscreenDialog;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final content = buildContent(context);
    if (!includeRouteSemantics) return content;
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: content,
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (adaptive && Theme.of(context).platform == TargetPlatform.android) {
      return PrismPageTransitionsBuilder(
        const PredictiveBackPageTransitionsBuilder(),
        leadingOnly: false,
        style: style,
      ).buildTransitions<T>(
        this,
        context,
        animation,
        secondaryAnimation,
        child,
      );
    }
    return PrismCupertinoPageTransitionsBuilder(
      style: style,
    ).buildTransitions<T>(this, context, animation, secondaryAnimation, child);
  }
}

/// A modal [PageRoute] with Liquid Prism's display-corner superellipse clip,
/// soft card shadow, and shadow-free iOS interactive edge back-swipe.
///
/// Works as a drop-in replacement for `CupertinoPageRoute` in `CupertinoApp`,
/// `MaterialApp`, `WidgetsApp`, and nested navigators without requiring a
/// `PageTransitionsTheme`. Set [adaptive] to true to use Android's
/// `PredictiveBackPageTransitionsBuilder` on Android.
///
/// ```dart
/// Navigator.of(context).push(
///   PrismPageRoute<void>(
///     title: 'Details',
///     builder: (_) => const DetailsPage(),
///   ),
/// );
/// ```
///
/// {@category Navigation & Chrome}
class PrismPageRoute<T> extends PageRoute<T> with PrismRouteTransitionMixin<T> {
  /// Creates a Liquid Prism page route whose primary content is built by
  /// [builder].
  new({
    required this.builder,
    this.title,
    super.settings,
    this.maintainState = true,
    super.fullscreenDialog,
    super.allowSnapshotting = true,
    super.barrierDismissible = false,
    this.includeRouteSemantics = true,
    this.style,
    this.adaptive = false,
  });

  /// Builds the primary contents of the route.
  final WidgetBuilder builder;

  @override
  final String? title;

  @override
  final bool maintainState;

  @override
  final bool includeRouteSemantics;

  @override
  final PrismPageTransitionStyle? style;

  @override
  final bool adaptive;

  @override
  Widget buildContent(BuildContext context) => builder(context);

  @override
  String get debugLabel => '${super.debugLabel}(${settings.name})';
}

/// A declarative [Page] that creates a [PrismPageRoute].
///
/// Use this with `Navigator.pages`, `CupertinoApp.router`, `go_router`
/// (`pageBuilder`), `auto_route`, or any other Navigator 2.0 router.
///
/// ```dart
/// GoRoute(
///   path: '/details',
///   pageBuilder: (context, state) => PrismPage<void>(
///     key: state.pageKey,
///     title: 'Details',
///     child: const DetailsPage(),
///   ),
/// )
/// ```
///
/// {@category Navigation & Chrome}
class PrismPage<T> extends Page<T> {
  /// Creates a declarative page backed by [PrismPageRoute].
  const new({
    required this.child,
    this.maintainState = true,
    this.title,
    this.fullscreenDialog = false,
    this.allowSnapshotting = true,
    this.includeRouteSemantics = true,
    this.style,
    this.adaptive = false,
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
  });

  /// Content displayed inside the created route.
  final Widget child;

  /// Optional title string for this route, used by `PrismBackButton` history.
  final String? title;

  /// Whether the route remains in memory when inactive.
  final bool maintainState;

  /// Whether the route presents as a fullscreen dialog rising from the bottom.
  final bool fullscreenDialog;

  /// Whether transitions may snapshot the route's layer during animation.
  final bool allowSnapshotting;

  /// Whether the route introduces a route scope in the semantics tree.
  final bool includeRouteSemantics;

  /// Optional transition style merged over `PrismThemeData.pageTransition`.
  final PrismPageTransitionStyle? style;

  /// Whether Android uses predictive back instead of the Cupertino slide.
  final bool adaptive;

  @override
  Route<T> createRoute(BuildContext context) =>
      _PageBasedPrismPageRoute<T>(page: this);
}

class _PageBasedPrismPageRoute<T> extends PageRoute<T>
    with PrismRouteTransitionMixin<T> {
  new({required PrismPage<T> page}) : super(settings: page);

  PrismPage<T> get _page => settings as PrismPage<T>;

  @override
  Widget buildContent(BuildContext context) => _page.child;

  @override
  String? get title => _page.title;

  @override
  bool get maintainState => _page.maintainState;

  @override
  bool get fullscreenDialog => _page.fullscreenDialog;

  @override
  bool get allowSnapshotting => _page.allowSnapshotting;

  @override
  bool get includeRouteSemantics => _page.includeRouteSemantics;

  @override
  PrismPageTransitionStyle? get style => _page.style;

  @override
  bool get adaptive => _page.adaptive;

  @override
  String get debugLabel => '${super.debugLabel}(${_page.name})';
}

class _PrismCupertinoSlideTransition extends StatefulWidget {
  const new({
    required this.primaryRouteAnimation,
    required this.secondaryRouteAnimation,
    required this.linearTransition,
    required this.child,
  });

  final Animation<double> primaryRouteAnimation;
  final Animation<double> secondaryRouteAnimation;
  final bool linearTransition;
  final Widget child;

  @override
  State<_PrismCupertinoSlideTransition> createState() =>
      _PrismCupertinoSlideTransitionState();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        DiagnosticsProperty<Animation<double>>(
          'primaryRouteAnimation',
          primaryRouteAnimation,
        ),
      )
      ..add(
        DiagnosticsProperty<Animation<double>>(
          'secondaryRouteAnimation',
          secondaryRouteAnimation,
        ),
      )
      ..add(
        FlagProperty(
          'linearTransition',
          value: linearTransition,
          ifTrue: 'linear',
        ),
      );
  }
}

class _PrismCupertinoSlideTransitionState
    extends State<_PrismCupertinoSlideTransition> {
  late Animation<Offset> _primaryPositionAnimation;
  late Animation<Offset> _secondaryPositionAnimation;
  CurvedAnimation? _primaryPositionCurve;
  CurvedAnimation? _secondaryPositionCurve;

  @override
  void initState() {
    super.initState();
    _setupAnimation();
  }

  @override
  void didUpdateWidget(covariant _PrismCupertinoSlideTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.primaryRouteAnimation != widget.primaryRouteAnimation ||
        oldWidget.secondaryRouteAnimation != widget.secondaryRouteAnimation ||
        oldWidget.linearTransition != widget.linearTransition) {
      _disposeCurve();
      _setupAnimation();
    }
  }

  @override
  void dispose() {
    _disposeCurve();
    super.dispose();
  }

  void _disposeCurve() {
    _primaryPositionCurve?.dispose();
    _secondaryPositionCurve?.dispose();
    _primaryPositionCurve = null;
    _secondaryPositionCurve = null;
  }

  void _setupAnimation() {
    if (!widget.linearTransition) {
      _primaryPositionCurve = CurvedAnimation(
        parent: widget.primaryRouteAnimation,
        curve: Curves.fastEaseInToSlowEaseOut,
        reverseCurve: Curves.fastEaseInToSlowEaseOut.flipped,
      );
      _secondaryPositionCurve = CurvedAnimation(
        parent: widget.secondaryRouteAnimation,
        curve: Curves.linearToEaseOut,
        reverseCurve: Curves.easeInToLinear,
      );
    }
    _primaryPositionAnimation =
        (_primaryPositionCurve ?? widget.primaryRouteAnimation).drive(
          _kRightMiddleTween,
        );
    _secondaryPositionAnimation =
        (_secondaryPositionCurve ?? widget.secondaryRouteAnimation).drive(
          _kMiddleLeftTween,
        );
  }

  @override
  Widget build(BuildContext context) {
    assert(debugCheckHasDirectionality(context), 'requires a Directionality');
    final textDirection = Directionality.of(context);
    return SlideTransition(
      position: _secondaryPositionAnimation,
      textDirection: textDirection,
      transformHitTests: false,
      child: SlideTransition(
        position: _primaryPositionAnimation,
        textDirection: textDirection,
        child: widget.child,
      ),
    );
  }
}

_PrismBackGestureController<T> _startPopGesture<T>(PageRoute<T> route) {
  assert(route.popGestureEnabled, 'pop gesture must be enabled to start');
  return _PrismBackGestureController<T>(
    navigator: route.navigator!,
    getIsCurrent: () => route.isCurrent,
    getIsActive: () => route.isActive,
    controller: _controllerOf(route.animation)!,
  );
}

class _PrismBackGestureDetector<T> extends StatefulWidget {
  const new({
    required this.enabledCallback,
    required this.onStartPopGesture,
    required this.backGestureWidth,
    required this.child,
  });

  final Widget child;
  final ValueGetter<bool> enabledCallback;
  final ValueGetter<_PrismBackGestureController<T>> onStartPopGesture;
  final double backGestureWidth;

  @override
  State<_PrismBackGestureDetector<T>> createState() =>
      _PrismBackGestureDetectorState<T>();

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(
        ObjectFlagProperty<ValueGetter<bool>>.has(
          'enabledCallback',
          enabledCallback,
        ),
      )
      ..add(
        ObjectFlagProperty<ValueGetter<_PrismBackGestureController<T>>>.has(
          'onStartPopGesture',
          onStartPopGesture,
        ),
      )
      ..add(DoubleProperty('backGestureWidth', backGestureWidth));
  }
}

class _PrismBackGestureDetectorState<T>
    extends State<_PrismBackGestureDetector<T>> {
  _PrismBackGestureController<T>? _backGestureController;
  _PrismBackGestureController<T>? _settlingController;
  late HorizontalDragGestureRecognizer _recognizer;

  @override
  void initState() {
    super.initState();
    _recognizer = HorizontalDragGestureRecognizer(debugOwner: this)
      ..onStart = _handleDragStart
      ..onUpdate = _handleDragUpdate
      ..onEnd = _handleDragEnd
      ..onCancel = _handleDragCancel;
  }

  @override
  void dispose() {
    _recognizer.dispose();
    final pending = _backGestureController ?? _settlingController;
    _backGestureController = null;
    _settlingController = null;
    if (pending != null && !pending.stopped) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        pending.stopIfNeeded();
      });
    }
    super.dispose();
  }

  void _handleDragStart(DragStartDetails details) {
    assert(mounted, 'drag start after dispose');
    if (_backGestureController != null || !widget.enabledCallback()) return;
    _settlingController?.stopIfNeeded();
    _settlingController = null;
    _backGestureController = widget.onStartPopGesture();
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    assert(mounted, 'drag update after dispose');
    final controller = _backGestureController;
    if (controller == null) return;
    final width = context.size?.width ?? 0;
    if (width <= 0) return;
    controller.dragUpdate(_convertToLogical(details.primaryDelta! / width));
  }

  void _handleDragEnd(DragEndDetails details) {
    assert(mounted, 'drag end after dispose');
    final controller = _backGestureController;
    _backGestureController = null;
    if (controller == null) return;
    final width = context.size?.width ?? 0;
    _settlingController = controller;
    controller.dragEnd(
      width <= 0
          ? 0
          : _convertToLogical(details.velocity.pixelsPerSecond.dx / width),
      onStopped: () {
        if (identical(_settlingController, controller)) {
          _settlingController = null;
        }
      },
    );
  }

  void _handleDragCancel() {
    assert(mounted, 'drag cancel after dispose');
    final controller = _backGestureController;
    _backGestureController = null;
    if (controller == null) return;
    _settlingController = controller;
    controller.dragEnd(
      0,
      onStopped: () {
        if (identical(_settlingController, controller)) {
          _settlingController = null;
        }
      },
    );
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (widget.enabledCallback()) {
      _recognizer.addPointer(event);
    }
  }

  double _convertToLogical(double value) =>
      switch (Directionality.of(context)) {
        TextDirection.rtl => -value,
        TextDirection.ltr => value,
      };

  @override
  Widget build(BuildContext context) {
    assert(debugCheckHasDirectionality(context), 'requires a Directionality');
    final dragAreaWidth = switch (Directionality.of(context)) {
      TextDirection.rtl => MediaQuery.paddingOf(context).right,
      TextDirection.ltr => MediaQuery.paddingOf(context).left,
    };
    return Stack(
      fit: StackFit.passthrough,
      children: <Widget>[
        widget.child,
        PositionedDirectional(
          start: 0,
          width: math.max(dragAreaWidth, widget.backGestureWidth),
          top: 0,
          bottom: 0,
          child: Listener(
            onPointerDown: _handlePointerDown,
            behavior: HitTestBehavior.translucent,
          ),
        ),
      ],
    );
  }
}

class _PrismBackGestureController<T> {
  new({
    required this.navigator,
    required this.controller,
    required this.getIsActive,
    required this.getIsCurrent,
  }) {
    navigator.didStartUserGesture();
  }

  final AnimationController controller;
  final NavigatorState navigator;
  final ValueGetter<bool> getIsActive;
  final ValueGetter<bool> getIsCurrent;

  bool _stopped = false;
  AnimationStatusListener? _statusListener;
  VoidCallback? _onStopped;

  bool get stopped => _stopped;

  void stopIfNeeded() {
    if (_stopped) return;
    _stopped = true;
    final listener = _statusListener;
    if (listener != null) {
      _statusListener = null;
      controller.removeStatusListener(listener);
    }
    if (navigator.mounted) {
      navigator.didStopUserGesture();
    }
    final onStopped = _onStopped;
    _onStopped = null;
    onStopped?.call();
  }

  void dragUpdate(double delta) {
    controller.value -= delta;
  }

  void dragEnd(double velocity, {VoidCallback? onStopped}) {
    _onStopped = onStopped;
    const animationCurve = Curves.fastEaseInToSlowEaseOut;
    final isCurrent = getIsCurrent();
    final bool animateForward;

    if (!isCurrent) {
      animateForward = getIsActive();
    } else if (velocity.abs() >= _kMinFlingVelocity) {
      animateForward = velocity <= 0;
    } else {
      animateForward = controller.value > 0.5;
    }

    if (animateForward) {
      controller.animateTo(
        1,
        duration: _kDroppedSwipePageAnimationDuration,
        curve: animationCurve,
      );
    } else {
      if (isCurrent) {
        navigator.pop();
      }
      if (!controller.isDismissed) {
        controller.animateBack(
          0,
          duration: _kDroppedSwipePageAnimationDuration,
          curve: animationCurve,
        );
      }
    }

    if (controller.isAnimating) {
      void handleStatus(AnimationStatus status) {
        stopIfNeeded();
      }

      _statusListener = handleStatus;
      controller.addStatusListener(handleStatus);
    } else {
      stopIfNeeded();
    }
  }
}
