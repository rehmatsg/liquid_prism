import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

import 'package:liquid_prism_example/showcase/model.dart';
import 'package:liquid_prism_example/showcase/pages.dart' show SliderRow;
import 'package:liquid_prism_example/showcase/widgets.dart';

/// A backdrop the studio lens can be dragged across.
class StudioBackdrop {
  /// Creates a [StudioBackdrop].
  const new(this.name, {this.art, this.asset});

  /// The display name shown under the backdrop's swatch.
  final String name;

  /// The showcase artwork palette, when this backdrop is one.
  final int? art;

  /// The bundled wallpaper image, when this backdrop is one.
  final String? asset;

  /// The showcase artwork backdrops, always available.
  static const artwork = [
    StudioBackdrop('Meadow', art: 0),
    StudioBackdrop('Dusk', art: 1),
    StudioBackdrop('Apricot', art: 2),
  ];

  /// Numbered wallpapers under assets/wallpapers, the artwork, then the rest.
  static Future<List<StudioBackdrop>> load() async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final images =
        manifest
            .listAssets()
            .where(
              (path) =>
                  path.startsWith('assets/wallpapers/') &&
                  RegExp(r'\.(jpe?g|png|webp)$').hasMatch(path),
            )
            .toList()
          ..sort();
    final numbered = RegExp(r'^\d+ ');
    StudioBackdrop photo(String path) => StudioBackdrop(
      Uri.decodeComponent(path.split('/').last)
          .replaceFirst(RegExp(r'\.[^.]+$'), '')
          .replaceFirst(numbered, ''),
      asset: path,
    );
    bool first(String path) =>
        numbered.hasMatch(Uri.decodeComponent(path.split('/').last));
    return [
      for (final path in images.where(first)) photo(path),
      ...artwork,
      for (final path in images.where((path) => !first(path))) photo(path),
    ];
  }
}

/// Paints a studio backdrop behind [child].
class StudioBackdropView extends StatelessWidget {
  /// Creates a [StudioBackdropView].
  const new({super.key, required this.backdrop, this.child});

  /// The backdrop to paint.
  final StudioBackdrop backdrop;

  /// The content displayed over the backdrop.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    if (backdrop.art case final art?) return Art(variant: art, child: child);
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(child: Image.asset(backdrop.asset!, fit: BoxFit.cover)),
        ?child,
      ],
    );
  }
}

/// The studio's draggable round lens, its backdrops and its optics.
class StudioLens extends StatefulWidget {
  /// Creates a [StudioLens].
  const new({super.key, required this.model});

  /// Shared showcase appearance and interaction state.
  final ShowcaseModel model;

  @override
  State<StudioLens> createState() => _StudioLensState();
}

class _StudioLensState extends State<StudioLens> {
  Offset position = const Offset(.5, .5);
  List<StudioBackdrop> backdrops = StudioBackdrop.artwork;

  @override
  void initState() {
    super.initState();
    unawaited(
      StudioBackdrop.load().then((all) {
        if (mounted) setState(() => backdrops = all);
      }),
    );
  }

  static const canvasHeight = 340.0;

  ShowcaseModel get m => widget.model;

  void _customize(VoidCallback update) => m.change(() {
    m.previewOptics = true;
    update();
  });

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final backdrop = backdrops[m.backdrop.clamp(0, backdrops.length - 1)];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final diameter = math.min(
              m.lensSize,
              math.min(constraints.maxWidth, canvasHeight) - 24,
            );
            final travelX = constraints.maxWidth - diameter - 24;
            final travelY = canvasHeight - diameter - 24;
            final radius = diameter / 2;
            return ClipPath(
              clipper: const CanvasClip(),
              child: SizedBox(
                height: canvasHeight,
                child: StudioBackdropView(
                  backdrop: backdrop,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 12 + position.dx * math.max(travelX, 0),
                        top: 12 + position.dy * math.max(travelY, 0),
                        width: diameter,
                        height: diameter,
                        child: Semantics(
                          label: 'Draggable glass preview',
                          child: RawGestureDetector(
                            behavior: HitTestBehavior.opaque,
                            gestures: {
                              ImmediateMultiDragGestureRecognizer:
                                  GestureRecognizerFactoryWithHandlers<
                                    ImmediateMultiDragGestureRecognizer
                                  >(
                                    ImmediateMultiDragGestureRecognizer.new,
                                    (recognizer) =>
                                        recognizer.onStart = (_) => _LensDrag(
                                          (delta) => setState(
                                            () => position = Offset(
                                              travelX <= 0
                                                  ? .5
                                                  : (position.dx +
                                                            delta.dx / travelX)
                                                        .clamp(0, 1),
                                              travelY <= 0
                                                  ? .5
                                                  : (position.dy +
                                                            delta.dy / travelY)
                                                        .clamp(0, 1),
                                            ),
                                          ),
                                        ),
                                  ),
                            },
                            child: PrismSurface(
                              key: const ValueKey('studio-lens'),
                              glass: m.glass,
                              shape: PrismShape.circle,
                              optics: PrismOptics(
                                edgeWidth: m.depth.clamp(
                                  1,
                                  math.min(64, radius),
                                ),
                                refraction: m.refraction,
                                frost: m.frost,
                                dispersion: m.dispersion,
                                light: m.light,
                                tint: const Color(0x08FFFFFF),
                              ),
                              child: const SizedBox.expand(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
        SizedBox(
          height: 76 + MediaQuery.textScalerOf(context).scale(11) * 1.4,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
            itemCount: backdrops.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final selected = m.backdrop == i;
              return PrismPressable(
                label: 'Use ${backdrops[i].name} backdrop',
                selected: selected,
                onPressed: () => m.change(() => m.backdrop = i),
                child: Column(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      padding: const EdgeInsets.all(2.5),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: selected ? m.tint : const Color(0x00000000),
                          width: 2.5,
                        ),
                      ),
                      child: ClipOval(
                        child: StudioBackdropView(backdrop: backdrops[i]),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      backdrops[i].name,
                      style: TextStyle(
                        fontSize: 11,
                        color: selected ? colors.label : colors.secondaryLabel,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        InsetSection(
          header: 'Lens',
          footer:
              'Size moves only this lens. The other sliders customize its '
              'optics; Whole app applies frost and bend everywhere.',
          children: [
            SliderRow(
              title: 'Size',
              value: m.lensSize,
              min: 80,
              max: 300,
              display: '${m.lensSize.round()}',
              onChanged: (v) => m.change(() => m.lensSize = v),
            ),
            SliderRow(
              title: 'Depth',
              value: m.depth,
              min: 1,
              max: 64,
              display: '${m.depth.round()}',
              onChanged: (v) => _customize(() => m.depth = v),
            ),
            SliderRow(
              title: 'Bend',
              value: m.refraction,
              max: 64,
              display: '${m.refraction.round()}',
              onChanged: (v) => _customize(() => m.refraction = v),
            ),
            SliderRow(
              title: 'Dispersion',
              value: m.dispersion,
              max: 3,
              display: m.dispersion.toStringAsFixed(2),
              onChanged: (v) => _customize(() => m.dispersion = v),
            ),
            SliderRow(
              title: 'Frost',
              value: m.frost,
              max: 12,
              display: m.frost.toStringAsFixed(1),
              onChanged: (v) => _customize(() => m.frost = v),
            ),
            SliderRow(
              title: 'Light',
              value: m.light,
              max: 2,
              display: m.light.toStringAsFixed(2),
              onChanged: (v) => _customize(() => m.light = v),
            ),
          ],
        ),
      ],
    );
  }
}

class _LensDrag extends Drag {
  new(this.onMove);
  final ValueChanged<Offset> onMove;

  @override
  void update(DragUpdateDetails details) => onMove(details.delta);
}
