import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:liquid_prism/src/core/prism_container_shape.dart';
import 'package:liquid_prism/src/core/prism_glass.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface_content.dart';
import 'package:liquid_prism/src/theme/dynamic_colors.dart';
import 'package:liquid_prism/src/theme/native_colors.dart';
import 'package:liquid_prism/src/theme/prism_theme.dart';

/// Selected-pill backdrop grading material without an independent glass rim.
///
/// Place it over glass, such as in the child of a `PrismSurface`, where it
/// enters and leaves with the surface. For a button with this look use
/// `PrismButtonVariant.inset`.
///
/// The pill reads what is painted behind it, so a `ColorFiltered`,
/// `ImageFiltered` or `ShaderMask` around it hides it, as does an `Opacity`
/// below 1 around more than the pill itself.
///
/// {@category Primitives}
class PrismSelection extends StatelessWidget {
  /// Creates a selection backdrop container around [child].
  const new({
    super.key,
    required this.selected,
    required this.child,
    this.shape = PrismShape.capsule,
    this.color,
    this.blur = 2,
  }) : assert(
         blur >= 0 && blur <= prismMaxBlur,
         'Blur must be between 0 and $prismMaxBlur.',
       );

  /// Whether the selection material is active.
  final bool selected;

  /// Content displayed inside the selection pill.
  final Widget child;

  /// Contour shape of the selection clip.
  final PrismShape shape;

  /// Optional solid/translucent fill replacing the native selection matrix.
  final Color? color;

  /// Independent backdrop blur sigma in logical pixels.
  ///
  /// It does not follow the glass beneath. `PrismTabBar` and
  /// `PrismButtonVariant.inset` choose theirs, and blur nothing over glass that
  /// is strongly frosted already, as the most tinted Liquid Glass setting is.
  final double blur;

  @override
  Widget build(BuildContext context) {
    if (!selected) return child;
    return ResolvedColorsBuilder(
      builder: (context, colors) {
        final dark =
            PrismTheme.materialBrightnessOf(context) == Brightness.dark;
        final fill = colors.maybe(color);
        final Widget content;
        if (colors.reduceTransparency) {
          content = ColoredBox(
            color: fill == null
                ? NativeOpaqueGlass.selection(dark: dark)
                : Color.alphaBlend(fill, NativeOpaqueGlass.fill(dark: dark)),
            child: child,
          );
        } else if (fill != null) {
          content = BackdropFilter(
            enabled: blur > 0,
            filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            child: ColoredBox(color: fill, child: child),
          );
        } else {
          content = BackdropFilter(
            filter: ui.ImageFilter.compose(
              outer: ui.ColorFilter.matrix(
                dark ? nativeDarkSelection : nativeLightSelection,
              ),
              inner: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            ),
            child: child,
          );
        }
        return PrismShapeClip(
          shape: shape,
          child: PrismSelectionBackdrop(
            hoisted: PrismSurfaceContent.frostOf(context) != null,
            child: content,
          ),
        );
      },
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(FlagProperty('selected', value: selected, ifTrue: 'selected'))
      ..add(DoubleProperty('blur', blur));
  }
}
