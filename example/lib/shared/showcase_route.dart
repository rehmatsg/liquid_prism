import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart' show PrismSystemChrome;

/// Keeps Duo chrome in place while a showcase destination changes.
PageRoute<T> showcaseRoute<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  RouteSettings? settings,
}) {
  final chrome = PrismSystemChrome.of(context);
  final media = MediaQuery.of(context);
  final duo =
      chrome?.hasHinge == true ||
      (chrome?.divisions.isNotEmpty ?? false) ||
      PrismChromePlacement.resolve(media.viewPadding).isRail;
  Widget page(BuildContext context) => ColoredBox(
    color: CupertinoDynamicColor.resolve(
      CupertinoTheme.of(context).scaffoldBackgroundColor,
      context,
    ),
    child: Builder(builder: builder),
  );
  if (!duo && !media.disableAnimations) {
    return CupertinoPageRoute<T>(builder: page, settings: settings);
  }
  return _StationaryPageRoute<T>(
    builder: page,
    settings: settings,
    reduceMotion: media.disableAnimations,
  );
}

class _StationaryPageRoute<T> extends PageRouteBuilder<T> {
  new({
    required WidgetBuilder builder,
    required bool reduceMotion,
    super.settings,
  }) : super(
         pageBuilder: (context, _, _) => builder(context),
         transitionDuration: reduceMotion
             ? Duration.zero
             : const Duration(milliseconds: 180),
         reverseTransitionDuration: reduceMotion
             ? Duration.zero
             : const Duration(milliseconds: 150),
       );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => CupertinoRouteTransitionMixin.buildPageTransitions<T>(
    this,
    context,
    kAlwaysCompleteAnimation,
    kAlwaysDismissedAnimation,
    FadeTransition(
      opacity: animation.drive(CurveTween(curve: Curves.easeOut)),
      child: child,
    ),
  );
}
