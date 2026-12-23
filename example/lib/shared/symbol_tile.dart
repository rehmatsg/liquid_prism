import 'package:cupertino_ui/cupertino_ui.dart';

import 'package:liquid_prism_example/shared/design.dart';

/// A white symbol on a rounded colored square, as in system settings rows.
class SymbolTile extends StatelessWidget {
  /// Creates a tile; [color] fills it.
  const new(this.icon, {super.key, required this.color, this.size = 30});

  /// The symbol.
  final IconData icon;

  /// The fill.
  final Color color;

  /// The side length in points.
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: continuousBox(color, size * .27),
      child: Icon(icon, size: size * .58, color: const Color(0xFFFFFFFF)),
    ),
  );
}
