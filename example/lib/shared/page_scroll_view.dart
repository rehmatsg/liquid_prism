import 'dart:math' as math;
import 'dart:ui' show DisplayFeatureState;

import 'package:cupertino_ui/cupertino_ui.dart';

import 'package:liquid_prism_example/shared/design.dart';

/// The scroll view of a scaffold body: clear of the bars, centred and readable.
///
/// The scaffold reports the space its chrome covers as `MediaQuery.padding`.
/// This view reads it from inside the body and pads its slivers by it, adds
/// the margin that centres a readable column on wide windows, keeps that
/// column on one side of a half-open fold, and stays scrollable when short
/// so pull to refresh always works.
class PageScrollView extends StatelessWidget {
  /// Creates a page scroll view of [slivers].
  const new({
    super.key,
    required this.slivers,
    this.controller,
    this.maxWidth = Space.readable,
  });

  /// The page content.
  final List<Widget> slivers;

  /// The page's scroll controller, which keeps its offset across tabs.
  final ScrollController? controller;

  /// The widest the content may grow.
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    final fold = MediaQuery.displayFeaturesOf(context)
        .where(
          (feature) =>
              feature.state == DisplayFeatureState.postureHalfOpened &&
              feature.bounds.height > feature.bounds.width,
        )
        .firstOrNull;
    return CustomScrollView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverLayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.crossAxisExtent;
            var left = insets.left;
            var right = insets.right;
            if (fold != null) {
              if (fold.bounds.left - left >=
                  width - right - fold.bounds.right) {
                right = width - fold.bounds.left;
              } else {
                left = fold.bounds.right;
              }
            }
            final centring = math.max(0, (width - left - right - maxWidth) / 2);
            return SliverPadding(
              padding: EdgeInsets.fromLTRB(
                left + centring,
                insets.top,
                right + centring,
                insets.bottom + Space.xl,
              ),
              sliver: SliverMainAxisGroup(slivers: slivers),
            );
          },
        ),
      ],
    );
  }
}
