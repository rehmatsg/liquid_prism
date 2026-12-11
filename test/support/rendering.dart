import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';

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
