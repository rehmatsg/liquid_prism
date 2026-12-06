import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:liquid_prism/primitives.dart';

/// The experiment displayed in the Studio.
enum StudioMode {
  /// Move and tune a single lens.
  lens,

  /// Show and hide grouped glass.
  motion,

  /// Drag lenses together to see them merge.
  merge,
}

/// The outline of the Studio lens.
enum LensShape {
  /// A circle.
  circle,

  /// A square with continuous corners.
  squircle,

  /// A pill twice as wide as it is tall.
  capsule,
}

/// A named starting point for the lens optics.
@immutable
class LensPreset {
  /// Creates a preset.
  const new(this.name, this.optics, {this.shape = LensShape.circle});

  /// The display name.
  final String name;

  /// The optics it applies.
  final PrismOptics optics;

  /// The outline it applies.
  final LensShape shape;
}

/// The Studio's presets: the package's own, then a few of the app's.
const lensPresets = [
  LensPreset('Lens', _lens),
  LensPreset('Clear', PrismOptics.clear),
  LensPreset('Frosted', PrismOptics.frosted, shape: LensShape.squircle),
  LensPreset('Smoked', PrismOptics.smoked, shape: LensShape.squircle),
  LensPreset(
    'Droplet',
    PrismOptics(
      edgeWidth: 40,
      refraction: 64,
      frost: 0,
      dispersion: .6,
      reflection: .5,
      tint: Color(0x00FFFFFF),
    ),
  ),
  LensPreset(
    'Prism',
    PrismOptics(
      edgeWidth: 28,
      refraction: 48,
      frost: 0,
      dispersion: 3,
      light: 1.4,
      tint: Color(0x00FFFFFF),
    ),
    shape: LensShape.capsule,
  ),
  LensPreset(
    'Pillow',
    PrismOptics(
      edgeWidth: 64,
      refraction: 20,
      frost: 4,
      dispersion: .1,
      saturation: 1.4,
      tint: Color(0x22FFFFFF),
    ),
    shape: LensShape.squircle,
  ),
];

const _lens = PrismOptics(
  edgeWidth: 32,
  refraction: 48,
  frost: 0,
  dispersion: 1.4,
  tint: Color(0x08FFFFFF),
);

/// Everything the Studio remembers between visits.
class StudioModel extends ChangeNotifier {
  StudioMode _mode = StudioMode.lens;
  int _wallpaper = 0;
  double _size = 180;
  LensShape _shape = LensShape.circle;
  PrismOptics _optics = _lens;
  Offset _center = const Offset(.5, .42);
  bool _expanded = false;
  bool _moved = false;

  /// The smallest lens size.
  static const double minSize = 64;

  /// The largest lens size.
  static const double maxSize = 360;

  /// Changes whenever a choice shown in the bar's menus changes: the
  /// wallpaper or a preset. Dragging and slider changes leave it alone.
  final ValueNotifier<int> choices = ValueNotifier(0);

  /// The selected experiment.
  StudioMode get mode => _mode;
  set mode(StudioMode value) {
    if (_mode == value) return;
    _update(() => _mode = value);
    choices.value++;
  }

  /// The index of the wallpaper under the lens.
  int get wallpaper => _wallpaper;
  set wallpaper(int value) {
    _update(() => _wallpaper = value);
    choices.value++;
  }

  /// The lens's height in points; a capsule is twice as wide.
  double get size => _size;
  set size(double value) =>
      _update(() => _size = value.clamp(minSize, maxSize));

  /// The lens's outline.
  LensShape get shape => _shape;
  set shape(LensShape value) => _update(() => _shape = value);

  /// The lens's optics.
  PrismOptics get optics => _optics;
  set optics(PrismOptics value) => _update(() => _optics = value);

  /// The lens's centre, as a fraction of the canvas.
  Offset get center => _center;

  /// Whether the control panel shows every setting.
  bool get expanded => _expanded;
  set expanded(bool value) => _update(() => _expanded = value);

  /// Whether the lens has been moved since the Studio opened or reset.
  bool get moved => _moved;

  /// The lens's size in points for its [shape].
  Size get lensSize => switch (_shape) {
    LensShape.capsule => Size(_size * 2, _size),
    LensShape.circle || LensShape.squircle => Size.square(_size),
  };

  /// Fits the lens to a resized canvas while preserving its aspect ratio.
  Size lensSizeIn(Size canvas) {
    final lens = lensSize;
    final scale = math.min<double>(
      1,
      math.min(canvas.width / lens.width, canvas.height / lens.height),
    );
    return lens * scale;
  }

  /// Moves the lens by [delta] points on a [canvas] of that size, keeping it
  /// inside the canvas.
  void move(Offset delta, Size canvas) => _update(() {
    _moved = true;
    final half = lensSizeIn(canvas) / 2;
    final x = (_center.dx * canvas.width + delta.dx).clamp(
      half.width,
      canvas.width - half.width,
    );
    final y = (_center.dy * canvas.height + delta.dy).clamp(
      half.height,
      canvas.height - half.height,
    );
    _center = Offset(
      canvas.width == 0 ? .5 : x / canvas.width,
      canvas.height == 0 ? .5 : y / canvas.height,
    );
  });

  /// Centres the lens on [point] of a [canvas] of that size, as far as it
  /// fits.
  void moveTo(Offset point, Size canvas) => move(
    point - Offset(_center.dx * canvas.width, _center.dy * canvas.height),
    canvas,
  );

  /// Applies [preset].
  void apply(LensPreset preset) {
    _update(() {
      _optics = preset.optics;
      _shape = preset.shape;
    });
    choices.value++;
  }

  /// Restores the lens, optics and wallpaper to where the Studio started.
  void reset() {
    _update(() {
      _wallpaper = 0;
      _size = 180;
      _shape = LensShape.circle;
      _optics = _lens;
      _center = const Offset(.5, .42);
      _moved = false;
    });
    choices.value++;
  }

  @override
  void dispose() {
    choices.dispose();
    super.dispose();
  }

  void _update(VoidCallback change) {
    change();
    notifyListeners();
  }
}
