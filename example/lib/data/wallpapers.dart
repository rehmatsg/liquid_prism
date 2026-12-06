import 'package:flutter/painting.dart';

/// A bundled photograph to show glass over.
class Wallpaper {
  /// Creates a wallpaper.
  const new(this.name, this.asset);

  /// The display name.
  final String name;

  /// The asset path.
  final String asset;

  /// The image, for widgets and precaching.
  ImageProvider get image => AssetImage(asset);
}

/// Every bundled wallpaper, in display order.
const wallpapers = [
  Wallpaper('Aurora', 'assets/wallpapers/aurora.jpg'),
  Wallpaper('Spectrum', 'assets/wallpapers/spectrum.jpg'),
  Wallpaper('Lake', 'assets/wallpapers/lake.jpg'),
  Wallpaper('Terracotta', 'assets/wallpapers/terracotta.jpg'),
  Wallpaper('Atrium', 'assets/wallpapers/atrium.jpg'),
  Wallpaper('Bloom', 'assets/wallpapers/bloom.jpg'),
  Wallpaper('Tide', 'assets/wallpapers/tide.jpg'),
  Wallpaper('Nightfall', 'assets/wallpapers/nightfall.jpg'),
];
