import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

import 'package:liquid_prism_example/data/wallpapers.dart';
import 'package:liquid_prism_example/features/studio/studio_model.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// The Studio's play area: a wallpaper filling the whole body and a lens
/// that can be dragged anywhere on it and pinched to resize.
class LensCanvas extends StatelessWidget {
  /// Creates the canvas for [studio].
  const new({super.key, required this.studio});

  /// The lens and wallpaper state.
  final StudioModel studio;

  /// The key of the canvas.
  static const canvasKey = ValueKey('studio-canvas');

  /// The key of the lens surface.
  static const lensKey = ValueKey('studio-lens');

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    key: canvasKey,
    builder: (context, constraints) {
      final canvas = constraints.biggest;
      final lens = studio.lensSize;
      final center = Offset(
        studio.center.dx * canvas.width,
        studio.center.dy * canvas.height,
      );
      final radius = lens.shortestSide / 2;
      final optics = studio.optics.copyWith(
        edgeWidth: math.min(studio.optics.edgeWidth, radius),
      );
      return WallpaperView(
        wallpaper: wallpapers[studio.wallpaper],
        child: Stack(
          children: [
            _Hint(visible: !studio.moved),
            Positioned(
              left: (center.dx - lens.width / 2).clamp(
                0,
                math.max(0, canvas.width - lens.width),
              ),
              top: (center.dy - lens.height / 2).clamp(
                0,
                math.max(0, canvas.height - lens.height),
              ),
              width: lens.width,
              height: lens.height,
              child: _LensGestures(
                studio: studio,
                canvas: canvas,
                child: PrismSurface(
                  key: lensKey,
                  shape: switch (studio.shape) {
                    LensShape.circle => PrismShape.circle,
                    LensShape.squircle => PrismShape.rect(
                      cornerRadius: lens.height * .3,
                    ),
                    LensShape.capsule => PrismShape.capsule,
                  },
                  optics: optics,
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _LensGestures extends StatefulWidget {
  const new({required this.studio, required this.canvas, required this.child});

  final StudioModel studio;
  final Size canvas;
  final Widget child;

  @override
  State<_LensGestures> createState() => _LensGesturesState();
}

class _LensGesturesState extends State<_LensGestures> {
  var _startSize = 0.0;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Lens',
    hint: 'Drag to move, pinch to resize',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onScaleStart: (_) => _startSize = widget.studio.size,
      onScaleUpdate: (details) {
        if (details.pointerCount > 1) {
          widget.studio.size = _startSize * details.scale;
        }
        widget.studio.move(details.focalPointDelta, widget.canvas);
      },
      child: widget.child,
    ),
  );
}

class _Hint extends StatelessWidget {
  const new({required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) {
    final insets = MediaQuery.paddingOf(context);
    return Positioned(
      left: insets.left + Space.page,
      right: insets.right + Space.page,
      top: insets.top + Space.s,
      child: IgnorePointer(
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: const Duration(milliseconds: 400),
          child: Text(
            'Drag the lens anywhere. Pinch to resize.',
            textAlign: TextAlign.center,
            style: AppText.subheadline.copyWith(
              color: const Color(0xFFFFFFFF),
              fontWeight: FontWeight.w600,
              shadows: const [Shadow(color: Color(0x66000000), blurRadius: 8)],
            ),
          ),
        ),
      ),
    );
  }
}
