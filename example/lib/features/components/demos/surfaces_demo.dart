import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

enum _Material { regular, clear, tinted, identity }

enum _Shape { rect, uneven, capsule, ellipse, circle }

/// Surfaces: materials, shapes, blur and shadow, on a draggable card.
class SurfacesDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<SurfacesDemo> createState() => _SurfacesDemoState();
}

class _SurfacesDemoState extends State<SurfacesDemo> {
  _Material _material = _Material.regular;
  _Shape _shape = _Shape.rect;
  var _blur = 0.0;
  var _customBlur = false;
  var _shadow = true;
  Offset _offset = Offset.zero;

  PrismGlass _glass(Color tint) => switch (_material) {
    _Material.regular => PrismGlass.regular,
    _Material.clear => PrismGlass.clear,
    _Material.tinted => PrismGlass.regular.tint(tint.withValues(alpha: .35)),
    _Material.identity => PrismGlass.identity,
  };

  @override
  Widget build(BuildContext context) {
    final tint = PrismTheme.tintOf(context);
    final size = switch (_shape) {
      _Shape.rect || _Shape.uneven => const Size(200, 130),
      _Shape.capsule => const Size(220, 76),
      _Shape.ellipse => const Size(220, 120),
      _Shape.circle => const Size.square(140),
    };
    return DemoPage(
      id: 'surfaces',
      wallpaper: 3,
      previewHeight: 320,
      preview: LayoutBuilder(
        builder: (context, constraints) {
          final travel = Offset(
            (constraints.maxWidth - size.width).clamp(0, 600) / 2,
            90,
          );
          return SizedBox(
            height: 280,
            child: Center(
              child: Transform.translate(
                offset: _offset,
                child: GestureDetector(
                  onPanUpdate: (details) => setState(() {
                    final next = _offset + details.delta;
                    _offset = Offset(
                      next.dx.clamp(-travel.dx, travel.dx),
                      next.dy.clamp(-travel.dy, travel.dy),
                    );
                  }),
                  child: Semantics(
                    label: 'Glass surface',
                    hint: 'Drag to move',
                    child: SizedBox.fromSize(
                      size: size,
                      child: PrismSurface(
                        key: const ValueKey('surfaces-preview'),
                        glass: _glass(tint),
                        blur: _customBlur ? _blur : null,
                        shadow: _shadow,
                        shape: switch (_shape) {
                          _Shape.rect => const PrismShape.rect(
                            cornerRadius: 30,
                          ),
                          _Shape.uneven => const PrismShape.uneven(
                            topLeading: 40,
                            topTrailing: 40,
                            bottomLeading: 12,
                            bottomTrailing: 12,
                          ),
                          _Shape.capsule => PrismShape.capsule,
                          _Shape.ellipse => PrismShape.ellipse,
                          _Shape.circle => PrismShape.circle,
                        },
                        child: const Center(
                          child: Icon(
                            CupertinoIcons.move,
                            size: 26,
                            color: onWallpaper,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
      sections: [
        PrismFormSection(
          header: const Text('Materials'),
          footer: const Text(
            'Regular keeps the backdrop sharp under a soft fill; clear is '
            'more transparent; identity draws only the content.',
          ),
          children: [
            ChoiceRow<_Material>(
              label: 'Material',
              value: _material,
              options: const {
                _Material.regular: 'Regular',
                _Material.clear: 'Clear',
                _Material.tinted: 'Tinted',
                _Material.identity: 'None',
              },
              onChanged: (value) => setState(() => _material = value),
            ),
          ],
        ),
        PrismFormSection(
          header: const Text('Options'),
          children: [
            ChoiceRow<_Shape>(
              label: 'Shape',
              value: _shape,
              options: const {
                _Shape.rect: 'Rounded',
                _Shape.uneven: 'Uneven',
                _Shape.capsule: 'Capsule',
                _Shape.ellipse: 'Ellipse',
                _Shape.circle: 'Circle',
              },
              onChanged: (value) => setState(() => _shape = value),
            ),
            SwitchRow(
              label: 'Shadow',
              value: _shadow,
              onChanged: (value) => setState(() => _shadow = value),
            ),
            SwitchRow(
              label: 'Custom Frost',
              value: _customBlur,
              onChanged: (value) => setState(() => _customBlur = value),
            ),
            if (_customBlur)
              SliderRow(
                label: 'Frost',
                value: _blur,
                max: 12,
                format: (value) => value.toStringAsFixed(1),
                onChanged: (value) => setState(() => _blur = value),
              ),
          ],
        ),
        PrismFormSection(
          header: const Text('Shapes'),
          children: [
            VariantBlock(
              label: 'Continuous corners, capsule and circle',
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final shape in const [
                    PrismShape.rect(cornerRadius: 18),
                    PrismShape.capsule,
                    PrismShape.circle,
                  ])
                    SizedBox(
                      width: shape == PrismShape.capsule ? 96 : 64,
                      height: 64,
                      child: PrismSurface(
                        glass: PrismGlass.regular.tint(
                          tint.withValues(alpha: .2),
                        ),
                        shape: shape,
                      ),
                    ),
                ],
              ),
            ),
            VariantBlock(
              label: 'Per-corner radii, ellipse and a custom border',
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final (shape, width) in const [
                    (
                      PrismShape.uneven(
                        topLeading: 24,
                        topTrailing: 24,
                        bottomTrailing: 6,
                      ),
                      80.0,
                    ),
                    (PrismShape.ellipse, 80.0),
                    (
                      PrismShape.custom(
                        StarBorder(points: 5, innerRadiusRatio: .5),
                      ),
                      64.0,
                    ),
                  ])
                    SizedBox(
                      width: width,
                      height: 64,
                      child: PrismSurface(
                        glass: PrismGlass.regular.tint(
                          tint.withValues(alpha: .2),
                        ),
                        shape: shape,
                      ),
                    ),
                ],
              ),
            ),
            VariantBlock(
              label: 'Concentric corners inside a card',
              child: Center(
                child: SizedBox(
                  width: 240,
                  height: 120,
                  child: PrismSurface(
                    shape: const PrismShape.rect(cornerRadius: 32),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 8,
                        children: [
                          for (var i = 0; i < 2; i++)
                            Expanded(
                              child: PrismSurface(
                                glass: PrismGlass.regular.tint(
                                  tint.withValues(alpha: .2),
                                ),
                                shape: const PrismShape.concentric(minimum: 8),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: Space.s),
      ],
    );
  }
}
