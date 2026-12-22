import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/primitives.dart' show PrismSystemChrome;

/// A sheet route that animates the page covered by another sheet.
class ShowcaseSheetRoute extends CupertinoSheetRoute<void> {
  /// Creates a [ShowcaseSheetRoute].
  new({required super.scrollableBuilder, super.topGap});

  /// Creates a sheet shaped like the native one for the window in [context].
  factory fitted(
    BuildContext context, {
    required Widget Function(BuildContext, ScrollController) scrollableBuilder,
  }) {
    final media = MediaQuery.of(context);
    final rail = _railOf(media.viewPadding);
    if (rail == 0) {
      return ShowcaseSheetRoute(scrollableBuilder: scrollableBuilder);
    }
    return ShowcaseSheetRoute(
      topGap: (_edgeInset / media.size.height).clamp(0.0, .9),
      scrollableBuilder: (context, controller) =>
          _DuoSheetFrame(child: scrollableBuilder(context, controller)),
    );
  }

  /// Opens [scrollableBuilder]'s page in a [ShowcaseSheetRoute.fitted] over
  /// the whole app.
  static Future<void> open(
    BuildContext context, {
    required Widget Function(BuildContext, ScrollController) scrollableBuilder,
  }) => Navigator.of(context, rootNavigator: true).push(
    ShowcaseSheetRoute.fitted(context, scrollableBuilder: scrollableBuilder),
  );

  static const _edgeInset = 8.0;
  static const _formWidth = 653.0;
  static const _minimumRail = 48.0;

  static double _railOf(EdgeInsets viewPadding) {
    final rail = viewPadding.left > viewPadding.right
        ? viewPadding.left
        : viewPadding.right;
    return rail >= _minimumRail ? rail : 0;
  }

  @override
  DelegatedTransitionBuilder get delegatedTransition => _coverPage;

  static Widget _coverPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    bool allowSnapshotting,
    Widget? child,
  ) => _CoveredPage(
    animation: secondaryAnimation,
    sheet: ModalRoute.of(context) is CupertinoSheetRoute,
    child: child,
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _CoveredPage(
    animation: secondaryAnimation,
    sheet: true,
    child: super.buildTransitions(
      context,
      animation,
      const AlwaysStoppedAnimation(0),
      child,
    ),
  );
}

class _CoveredPage extends StatefulWidget {
  const new({
    required this.animation,
    required this.sheet,
    required this.child,
  });

  final Animation<double> animation;
  final bool sheet;
  final Widget? child;

  @override
  State<_CoveredPage> createState() => _CoveredPageState();
}

class _CoveredPageState extends State<_CoveredPage> {
  late CurvedAnimation _curve;

  void _configure() {
    _curve = CurvedAnimation(
      parent: widget.animation,
      curve: Curves.linearToEaseOut,
      reverseCurve: Curves.easeInToLinear,
    );
  }

  @override
  void initState() {
    super.initState();
    _configure();
  }

  @override
  void didUpdateWidget(_CoveredPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animation != widget.animation) {
      _curve.dispose();
      _configure();
    }
  }

  @override
  void dispose() {
    _curve.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.animation,
    child: widget.child,
    builder: (context, child) {
      final progress = Navigator.of(context).userGestureInProgress
          ? widget.animation.value
          : _curve.value;
      final displayRadius = PrismSystemChrome.displayCornerRadiusOf(context);
      final fallbackTop = MediaQuery.viewPaddingOf(context).top * .9;
      final startRadius = displayRadius != null
          ? BorderRadius.only(
              topLeft: displayRadius.topLeft,
              topRight: displayRadius.topRight,
            )
          : BorderRadius.vertical(
              top: Radius.circular(fallbackTop > 20 ? fallbackTop : 0),
            );
      final radius = widget.sheet
          ? const BorderRadius.vertical(top: Radius.circular(12))
          : BorderRadius.lerp(
              startRadius,
              BorderRadius.circular(12),
              progress,
            )!;
      final clipRadius = progress == 0 ? BorderRadius.zero : radius;
      final dark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
      final dim =
          ShowcaseSheetRoute._railOf(MediaQuery.viewPaddingOf(context)) > 0
          ? .28
          : .1;
      return FractionalTranslation(
        translation: Offset(0, (widget.sheet ? -.005 : .07) * progress),
        child: Transform.scale(
          scale: 1 - .0835 * progress,
          alignment: Alignment.topCenter,

          child: Stack(
            fit: StackFit.passthrough,
            children: [
              if (child != null)
                ClipRSuperellipse(borderRadius: clipRadius, child: child),
              if (!widget.sheet && progress > 0)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        shape: RoundedSuperellipseBorder(
                          borderRadius: clipRadius,
                        ),
                        color:
                            (dark
                                    ? const Color(0xffc8c8c8)
                                    : CupertinoColors.black)
                                .withValues(alpha: dim * progress),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

class _DuoSheetFrame extends StatelessWidget {
  const new({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final rail = ShowcaseSheetRoute._railOf(media.viewPadding);
    const inset = ShowcaseSheetRoute._edgeInset;
    const radius = BorderRadius.vertical(top: Radius.circular(38));
    if (media.size.width - 2 * rail >= ShowcaseSheetRoute._formWidth) {
      return Center(
        child: SizedBox(
          width: ShowcaseSheetRoute._formWidth,
          child: ClipRSuperellipse(borderRadius: radius, child: child),
        ),
      );
    }
    EdgeInsets trimmed(EdgeInsets insets) => insets.copyWith(
      left: (insets.left - inset).clamp(0.0, double.infinity),
      right: (insets.right - inset).clamp(0.0, double.infinity),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: inset),
      child: MediaQuery(
        data: media.copyWith(
          padding: trimmed(media.padding),
          viewPadding: trimmed(media.viewPadding),
        ),
        child: ClipRSuperellipse(borderRadius: radius, child: child),
      ),
    );
  }
}
