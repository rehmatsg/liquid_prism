import 'package:cupertino_ui/cupertino_ui.dart';

import 'package:liquid_prism_example/data/wallpapers.dart';

/// Paints [wallpaper] edge to edge behind [child].
class WallpaperView extends StatelessWidget {
  /// Creates a wallpaper backdrop.
  const new({super.key, required this.wallpaper, this.child});

  /// The photograph to paint.
  final Wallpaper wallpaper;

  /// Content painted over the photograph.
  final Widget? child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Image(
        image: wallpaper.image,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (context, error, stack) => const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF5E5CE6), Color(0xFF30B0C7), Color(0xFFFF9F0A)],
            ),
          ),
        ),
      ),
      ?child,
    ],
  );
}
