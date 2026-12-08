import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/physics.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Groups: shared passes and liquid merging between nearby glass.
class GroupsDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<GroupsDemo> createState() => _GroupsDemoState();
}

class _GroupsDemoState extends State<GroupsDemo>
    with SingleTickerProviderStateMixin {
  static const _blue = (Offset(-66, -16), 30.0);
  static const _green = (Offset(-2, 48), 26.0);
  static const _orbRadius = 30.0;

  var _spacing = 40.0;
  var _gap = 8.0;
  var _union = true;
  var _orb = const Offset(72, 0);
  Offset _from = Offset.zero;
  Offset _to = Offset.zero;
  late final AnimationController _snap =
      AnimationController.unbounded(vsync: this)..addListener(
        () => setState(() => _orb = Offset.lerp(_from, _to, _snap.value)!),
      );

  @override
  void dispose() {
    _snap.dispose();
    super.dispose();
  }

  Offset _bounded(Offset offset, double width) => Offset(
    offset.dx.clamp(32 - width / 2, width / 2 - 32),
    offset.dy.clamp(-52.0, 52.0),
  );

  void _settle(double width) {
    final apart = _spacing * .8;
    var nearest = _blue;
    var nearestGap = double.infinity;
    for (final shape in [_blue, _green]) {
      final gap = (_orb - shape.$1).distance - _orbRadius - shape.$2;
      if (gap < nearestGap) {
        nearest = shape;
        nearestGap = gap;
      }
    }
    final joined = _spacing * .12;
    if (nearestGap >= apart || nearestGap <= joined) return;
    final target = nearestGap < _spacing * .3 ? joined : apart;
    final away = _orb - nearest.$1;
    final direction = away.distance < .01
        ? const Offset(1, 0)
        : away / away.distance;
    _from = _orb;
    _to = _bounded(
      nearest.$1 + direction * (_orbRadius + nearest.$2 + target),
      width,
    );
    _snap
      ..value = 0
      ..animateWith(
        SpringSimulation(
          SpringDescription.withDurationAndBounce(
            duration: const Duration(milliseconds: 420),
            bounce: .28,
          ),
          0,
          1,
          0,
        ),
      );
  }

  Widget _orbAt(Offset center, double radius, Color color, IconData icon) =>
      Positioned(
        left: center.dx - radius,
        top: center.dy - radius,
        child: PrismSurface(
          glass: PrismGlass.regular.tint(color).interactive(),
          shape: PrismShape.circle,
          child: SizedBox.square(
            dimension: radius * 2,
            child: Icon(icon, color: onWallpaper, size: radius * .8),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    return DemoPage(
      id: 'groups',
      wallpaper: 5,
      previewHeight: 320,
      preview: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const WallpaperCaption('Drag the heart toward the others.'),
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              final center = Offset(width / 2, 84);
              final orb = center + _bounded(_orb, width);
              return SizedBox(
                height: 168,
                child: PrismGroup(
                  spacing: _spacing,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _orbAt(
                        center + _blue.$1,
                        _blue.$2,
                        colors.blue,
                        CupertinoIcons.star_fill,
                      ),
                      _orbAt(
                        center + _green.$1,
                        _green.$2,
                        colors.green,
                        CupertinoIcons.sparkles,
                      ),
                      Positioned(
                        left: orb.dx - _orbRadius,
                        top: orb.dy - _orbRadius,
                        child: Semantics(
                          label: 'Heart',
                          hint: 'Drag near the other glass to merge',
                          child: GestureDetector(
                            key: const ValueKey('groups-orb'),
                            onPanStart: (_) => _snap.stop(),
                            onPanUpdate: (details) => setState(
                              () =>
                                  _orb = _bounded(_orb + details.delta, width),
                            ),
                            onPanEnd: (_) => _settle(width),
                            onPanCancel: () => _settle(width),
                            child: PrismSurface(
                              glass: PrismGlass.regular
                                  .tint(colors.pink)
                                  .interactive(),
                              shape: PrismShape.circle,
                              child: const SizedBox.square(
                                dimension: _orbRadius * 2,
                                child: Icon(
                                  CupertinoIcons.heart_fill,
                                  color: onWallpaper,
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          PrismGroup(
            spacing: _spacing,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                PrismSurface(
                  glass: PrismGlass.regular.interactive(),
                  shape: PrismShape.capsule,
                  child: const SizedBox(
                    width: 108,
                    height: 48,
                    child: Center(
                      child: Text(
                        'Together',
                        style: TextStyle(
                          color: onWallpaper,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(width: _gap),
                PrismSurface(
                  glass: PrismGlass.regular.tint(colors.blue).interactive(),
                  shape: PrismShape.circle,
                  child: const SizedBox.square(
                    dimension: 48,
                    child: Icon(
                      CupertinoIcons.plus,
                      color: onWallpaper,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      sections: [
        PrismFormSection(
          header: const Text('Options'),
          footer: const Text(
            'Glass in one group shares its backdrop captures. Within the '
            'spacing, shapes flow together and blend their tints.',
          ),
          children: [
            SliderRow(
              key: const ValueKey('groups-spacing'),
              label: 'Merge Spacing',
              value: _spacing,
              max: 60,
              format: (value) => '${value.round()} pt',
              onChanged: (value) => setState(() => _spacing = value),
            ),
            SliderRow(
              label: 'Gap',
              value: _gap,
              min: -6,
              max: 36,
              format: (value) => '${value.round()} pt',
              onChanged: (value) => setState(() => _gap = value),
            ),
          ],
        ),
        PrismFormSection(
          header: const Text('Union'),
          footer: const Text(
            'Glass under the same PrismUnion id in one group draws as one '
            'shape around all of it, however far apart.',
          ),
          children: [
            SwitchRow(
              label: 'Union',
              value: _union,
              onChanged: (value) => setState(() => _union = value),
            ),
            VariantBlock(
              label: 'Three buttons 24 points apart',
              child: Center(
                child: PrismGroup(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 24,
                    children: [
                      for (final (label, icon) in const [
                        ('Bold', CupertinoIcons.bold),
                        ('Italic', CupertinoIcons.italic),
                        ('Underline', CupertinoIcons.underline),
                      ])
                        PrismUnion(
                          id: _union ? 'format' : label,
                          child: PrismButton.icon(
                            label: label,
                            icon: Icon(icon),
                            onPressed: () {},
                          ),
                        ),
                    ],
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
