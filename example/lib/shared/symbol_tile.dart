import 'package:cupertino_ui/cupertino_ui.dart';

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
      decoration: ShapeDecoration(
        color: color,
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(size * .27),
        ),
      ),
      child: Icon(icon, size: size * .58, color: const Color(0xFFFFFFFF)),
    ),
  );
}
