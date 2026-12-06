import 'package:cupertino_ui/cupertino_ui.dart';

import 'package:liquid_prism_example/data/wallpapers.dart';
import 'package:liquid_prism_example/shared/design.dart';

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

/// Ink for content drawn straight on a wallpaper.
const Color onWallpaper = Color(0xFFFFFFFF);

/// A caption for content drawn straight on a wallpaper.
class WallpaperCaption extends StatelessWidget {
  /// Creates a caption.
  const new(this.text, {super.key});

  /// The caption.
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: AppText.subheadline.copyWith(
      color: onWallpaper,
      fontWeight: FontWeight.w600,
      shadows: const [Shadow(color: Color(0x66000000), blurRadius: 8)],
    ),
  );
}
