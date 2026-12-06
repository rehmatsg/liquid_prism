import 'package:flutter/painting.dart';

/// A bundled photograph to show glass over.
class Wallpaper {
  /// Creates a wallpaper.
  const new(this.name, this.asset, {required this.dark});

  /// The display name.
  final String name;

  /// The asset path.
  final String asset;

  /// Whether the photograph is mostly dark, so content over it uses light ink.
  final bool dark;

  /// The image, for widgets and precaching.
  ImageProvider get image => AssetImage(asset);
}

/// Every bundled wallpaper, in display order.
const wallpapers = [
  Wallpaper('Aurora', 'assets/wallpapers/aurora.jpg', dark: false),
  Wallpaper('Spectrum', 'assets/wallpapers/spectrum.jpg', dark: false),
  Wallpaper('Lake', 'assets/wallpapers/lake.jpg', dark: false),
  Wallpaper('Terracotta', 'assets/wallpapers/terracotta.jpg', dark: false),
  Wallpaper('Atrium', 'assets/wallpapers/atrium.jpg', dark: false),
  Wallpaper('Bloom', 'assets/wallpapers/bloom.jpg', dark: true),
  Wallpaper('Tide', 'assets/wallpapers/tide.jpg', dark: true),
  Wallpaper('Nightfall', 'assets/wallpapers/nightfall.jpg', dark: true),
];
