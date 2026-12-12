import 'package:cupertino_ui/cupertino_ui.dart';

import 'package:liquid_prism_example/shared/design.dart';

/// A labelled row in a bright color, for content to scroll under glass.
class HueRow extends StatelessWidget {
  /// Creates the row at [index]; each index steps the hue around the wheel.
  const new({super.key, required this.index, required this.label});

  /// The row's position in its list.
  final int index;

  /// The row's text.
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    height: 64,
    margin: const EdgeInsets.only(bottom: Space.s),
    padding: const EdgeInsets.symmetric(horizontal: Space.l),
    alignment: AlignmentDirectional.centerStart,
    decoration: BoxDecoration(
      color: HSLColor.fromAHSL(1, (index * 23) % 360, .7, .6).toColor(),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Text(
      label,
      style: const TextStyle(fontSize: 17, color: Color(0xFF111111)),
    ),
  );
}
