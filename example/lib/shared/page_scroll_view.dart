import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';

import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/fold_layout.dart';

/// The scroll view of a scaffold body: clear of the bars, centred and readable.
///
/// The scaffold reports the space its chrome covers as `MediaQuery.padding`.
/// This view reads it from inside the body and pads its slivers by it, keeps
/// a readable column on wide windows aligned with the large title, keeps that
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
    return CustomScrollView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverLayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.crossAxisExtent;
            final pane = showcasePane(
              context,
              Size(width, MediaQuery.sizeOf(context).height),
              insets,
            );
            final spare = math.max(0, pane.width - maxWidth);
            final rtl = Directionality.of(context) == TextDirection.rtl;
            return SliverPadding(
              padding: EdgeInsets.fromLTRB(
                pane.left + (rtl ? spare : 0),
                insets.top,
                width - pane.right + (rtl ? 0 : spare),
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
