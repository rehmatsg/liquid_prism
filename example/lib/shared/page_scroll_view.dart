import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';

import 'package:liquid_prism_example/shared/design.dart';

/// The scroll view of a scaffold body: clear of the bars, centred and readable.
///
/// The scaffold reports the space its chrome covers as `MediaQuery.padding`.
/// This view reads it from inside the body and pads its slivers by it, adds
/// the margin that centres a readable column on wide windows, and stays
/// scrollable when short so pull to refresh always works.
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
    return CustomScrollView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverLayoutBuilder(
          builder: (context, constraints) {
            final available =
                constraints.crossAxisExtent - insets.left - insets.right;
            final centring = math.max(0, (available - maxWidth) / 2);
            return SliverPadding(
              padding: EdgeInsets.fromLTRB(
                insets.left + centring,
                insets.top,
                insets.right + centring,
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
