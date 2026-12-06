import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';

import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/fold_layout.dart';

/// A scroll view that fills the available pane and clears the scaffold bars.
class PageScrollView extends StatelessWidget {
  /// Creates a page scroll view of [slivers].
  const new({
    super.key,
    required this.slivers,
    this.controller,
    this.maxWidth = double.infinity,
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
