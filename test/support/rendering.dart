import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';

/// Regular glass in light appearance, as a plain surface resolves it.
final PrismRecipe plainRecipe = PrismRecipe.resolve(
  PrismGlass.regular,
  Brightness.light,
  PrismRole.surface,
  customOptics: false,
);

/// A detached optical surface laid out at [size].
RenderPrismSurface glassSurface(
  ui.FragmentProgram program, {
  PrismRecipe? recipe,
  PrismOptics? style,
  PrismShape shape = PrismShape.capsule,
  Size size = const Size(60, 48),
  List<FrostPass> frost = const [],
  double bleed = 0,
  bool sizedLens = false,
  double press = 0,
  double pixelRatio = 3,
}) => RenderPrismSurface(
  program.fragmentShader(),
  style ?? (recipe ?? plainRecipe).optics,
  shape,
  recipe ?? plainRecipe,
  frost,
  bleed,
  sizedLens,
  press,
  pixelRatio,
  null,
)..layout(BoxConstraints.tight(size));

/// The optical surface widget, at rest unless told otherwise.
PrismSurfaceRenderWidget glassWidget(
  ui.FragmentShader shader, {
  Key? key,
  PrismRecipe? recipe,
  PrismShape shape = PrismShape.capsule,
  List<FrostPass> frost = const [],
  PrismPresenceGeometry? geometry,
  Listenable? presence,
  PrismGroupData? group,
  double pixelRatio = 3,
  Object? union,
  Widget? child,
}) => PrismSurfaceRenderWidget(
  key: key,
  shader: shader,
  style: (recipe ?? plainRecipe).optics,
  shape: shape,
  recipe: recipe ?? plainRecipe,
  frost: frost,
  bleed: 0,
  sizedLens: false,
  press: 0,
  held: PrismStretchTransform.identity,
  geometry: geometry,
  presence: presence,
  group: group,
  pixelRatio: pixelRatio,
  union: union,
  child: child,
);

Widget glassHarness({
  required Widget child,
  required GlobalKey imageKey,
  Brightness platformBrightness = Brightness.dark,
  bool reduceMotion = false,
  Color background = const Color(0xFF666666),
}) => WidgetsApp(
  color: const Color(0xFF666666),
  builder: (context, _) => MediaQuery(
    data: MediaQueryData(
      platformBrightness: platformBrightness,
      disableAnimations: reduceMotion,
    ),
    child: Center(
      child: RepaintBoundary(
        key: imageKey,
        child: SizedBox(
          width: 240,
          height: 160,
          child: ColoredBox(
            color: background,
            child: Center(child: child),
          ),
        ),
      ),
    ),
  ),
);

Future<List<List<int>>> pixelsAt(
  WidgetTester tester,
  GlobalKey imageKey,
  List<Offset> points,
) async {
  final boundary =
      imageKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  return (await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = (await image.toByteData())!;
    final bytes = data.buffer.asUint8List();
    final pixels = [
      for (final point in points)
        bytes.sublist(
          (point.dy.toInt() * image.width + point.dx.toInt()) * 4,
          (point.dy.toInt() * image.width + point.dx.toInt()) * 4 + 4,
        ),
    ];
    image.dispose();
    return pixels;
  }))!;
}

Iterable<PrismStretchTransform> stretchesAbove(
  WidgetTester tester,
  Finder finder,
) => tester
    .renderObjectList<RenderPrismStretchBox>(
      find.ancestor(of: finder, matching: find.byType(PrismStretchBox)),
    )
    .map((box) => box.stretch);

double visibleWidth(WidgetTester tester, Finder finder) =>
    tester.getBottomRight(finder).dx - tester.getTopLeft(finder).dx;

String uniformDigest(Iterable<List<double>> packets) {
  var hash = 0x811c9dc5;
  for (final packet in packets) {
    final rounded = Float64List.fromList([
      for (final value in packet) (value * 1e6).roundToDouble() + 0.0,
    ]);
    for (final byte in rounded.buffer.asUint8List()) {
      hash = ((hash ^ byte) * 0x01000193) & 0xffffffff;
    }
  }
  return hash.toRadixString(16).padLeft(8, '0');
}
