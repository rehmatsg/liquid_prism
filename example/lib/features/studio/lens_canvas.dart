import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/data/wallpapers.dart';
import 'package:liquid_prism_example/features/studio/studio_model.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// The Studio's play area: a wallpaper filling the whole body and a lens
/// that can be dragged anywhere on it and pinched to resize.
class LensCanvas extends StatelessWidget {
  /// Creates the canvas for [studio].
  const new({super.key, required this.studio, required this.pane});

  /// The lens and wallpaper state.
  final StudioModel studio;

  /// The playable pane inside the canvas.
  final Rect pane;

  /// The key of the canvas.
  static const ValueKey<String> canvasKey = ValueKey('studio-canvas');

  /// The key of the lens surface.
  static const ValueKey<String> lensKey = ValueKey('studio-lens');

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    key: canvasKey,
    builder: (context, constraints) {
      final canvas = constraints.biggest;
      final lens = studio.lensSizeIn(canvas);
      final center = Offset(
        studio.moved ? studio.center.dx * canvas.width : pane.center.dx,
        studio.center.dy * canvas.height,
      );
      final radius = lens.shortestSide / 2;
      final optics = studio.optics.copyWith(
        edgeWidth: math.min(studio.optics.edgeWidth, radius),
      );
      return _CanvasGestures(
        studio: studio,
        canvas: canvas,
        center: center,
        child: WallpaperView(
          wallpaper: wallpapers[studio.wallpaper],
          child: Stack(
            children: [
              Positioned(
                left: pane.left + Space.page,
                right: canvas.width - pane.right + Space.page,
                top: pane.top + Space.s,
                child: _Hint(visible: !studio.moved),
              ),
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
                child: Semantics(
                  label: 'Lens',
                  hint: 'Drag anywhere to move, pinch to resize',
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
        ),
      );
    },
  );
}

class _CanvasGestures extends StatefulWidget {
  const new({
    required this.studio,
    required this.canvas,
    required this.center,
    required this.child,
  });

  final StudioModel studio;
  final Size canvas;
  final Offset center;
  final Widget child;

  @override
  State<_CanvasGestures> createState() => _CanvasGesturesState();
}

class _CanvasGesturesState extends State<_CanvasGestures> {
  double _startSize = 0;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTapUp: (details) =>
        widget.studio.moveTo(details.localPosition, widget.canvas),
    onScaleStart: (_) => _startSize = widget.studio.size,
    onScaleUpdate: (details) {
      if (details.pointerCount > 1) {
        widget.studio.size = _startSize * details.scale;
      }
      final delta = details.focalPointDelta;
      if (widget.studio.moved) {
        widget.studio.move(delta, widget.canvas);
      } else {
        widget.studio.moveTo(widget.center + delta, widget.canvas);
      }
    },
    child: widget.child,
  );
}

class _Hint extends StatelessWidget {
  const new({required this.visible});

  final bool visible;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedOpacity(
      opacity: visible ? 1 : 0,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 180),
      child: Text(
        'Drag anywhere to move the lens. Pinch to resize.',
        textAlign: TextAlign.center,
        style: AppText.subheadline.copyWith(
          color: const Color(0xFFFFFFFF),
          fontWeight: FontWeight.w600,
          shadows: const [Shadow(color: Color(0x66000000), blurRadius: 8)],
        ),
      ),
    ),
  );
}
