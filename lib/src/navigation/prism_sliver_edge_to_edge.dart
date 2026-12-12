import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// A `PrismScaffold.slivers` entry laid out under side chrome such as a rail.
///
/// {@category Navigation & Chrome}
class PrismSliverEdgeToEdge extends StatelessWidget {
  /// Creates a full-width sliver from [sliver].
  const new({super.key, required this.sliver});

  /// Creates a full-width sliver from a box [child].
  new box({super.key, required Widget child})
    : sliver = SliverToBoxAdapter(child: child);

  /// Sliver laid out across the full scaffold width.
  final Widget sliver;

  @override
  Widget build(BuildContext context) => sliver;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<Widget>('sliver', sliver));
  }
}
