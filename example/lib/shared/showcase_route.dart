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
  if (!duo && !media.disableAnimations) {
    return CupertinoPageRoute<T>(builder: builder, settings: settings);
  }
  return PageRouteBuilder<T>(
    settings: settings,
    pageBuilder: (context, _, _) => builder(context),
    transitionDuration: media.disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 180),
    reverseTransitionDuration: media.disableAnimations
        ? Duration.zero
        : const Duration(milliseconds: 150),
    transitionsBuilder: (context, animation, _, child) => FadeTransition(
      opacity: animation.drive(CurveTween(curve: Curves.easeOut)),
      child: child,
    ),
  );
}
