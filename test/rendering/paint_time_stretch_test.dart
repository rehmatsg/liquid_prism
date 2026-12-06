import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';

const _pixelRatio = 3.0;
const _centre = Offset(30, 24);
const _originX = 2;
const _originY = 3;
const _scale = 6;
const _invisible = 44;

late ui.FragmentProgram _program;

class _Glass extends StatelessWidget {
  const new({super.key, this.grouped = false});

  final bool grouped;

  @override
  Widget build(BuildContext context) {
    final scope = PrismPresence.maybeData(context);
    final geometry = scope == null
        ? null
        : PrismPresenceGeometryScope.of(context);
    final recipe = PrismRecipe.resolve(
      PrismGlass.regular,
      ui.Brightness.light,
      PrismRole.surface,
      customOptics: false,
    ).withPresence(scope?.progress.value.clamp(0.0, 1.0) ?? 1);
    return PrismSurfaceRenderWidget(
      shader: _program.fragmentShader(),
      style: recipe.optics(PrismShape.capsule.radius),
      shape: PrismShape.capsule,
      recipe: recipe,
      frost: const [],
      bleed: 0,
      sizedLens: false,
      press: 0,
      held: PrismStretchTransform.identity,
      geometry: geometry,
      presence: geometry == null ? null : scope?.progress,
      group: grouped ? PrismGroupScope.of(context) : null,
      pixelRatio: _pixelRatio,
      child: const SizedBox(width: 60, height: 48),
    );
  }
}

final GlobalKey _entering = GlobalKey();
final GlobalKey _source = GlobalKey();

Widget _app(bool visible, double gap) => CupertinoApp(
  home: Transform.translate(
    offset: const Offset(0, 2000),
    child: Center(
      child: PrismGroup(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Opacity(opacity: 0, child: _Glass(key: _source, grouped: true)),
            SizedBox(width: 10 + gap),
            SizedBox(
              width: 60,
              height: 48,
              child: PrismVisibility(
                visible: visible,
                transition: PrismTransition.matchedGeometry,
                child: _Glass(key: _entering),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);

RenderPrismSurface _surface(GlobalKey key) =>
    key.currentContext!.findRenderObject()! as RenderPrismSurface;

List<double> _packet(GlobalKey key) {
  final surface = _surface(key);
  return [...surface.uniforms(), ...surface.glassTransform().storage];
}

String _digest(Iterable<List<double>> packets) {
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

Offset _matchedOrigin(Offset source, Offset topLeft, double scale) {
  final progress = (scale - .2) / .8;
  return topLeft +
      _centre * (1 - scale) +
      (source - topLeft - _centre) * (1 - progress);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    _program = await ui.FragmentProgram.fromAsset('shaders/glass.frag');
  });

  testWidgets('a static matched transition sends the uniforms it sent before '
      'the stretch moved to paint', (tester) async {
    final entering = <List<double>>[];
    final source = <List<double>>[];
    void record() {
      entering.add(_packet(_entering));
      source.add(_packet(_source));
    }

    await tester.pumpWidget(_app(false, 0));
    await tester.pumpWidget(_app(true, 0));
    record();
    final first = List.of(entering.single);
    final sourceCentre = tester.getCenter(find.byKey(_source));
    final topLeft = tester.getTopLeft(find.byKey(_entering));
    for (var frame = 0; frame < 45; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      record();
    }
    await tester.pumpWidget(_app(false, 0));
    record();
    for (var frame = 0; frame < 45; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      record();
    }

    expect(first[_invisible], 1, reason: 'the first frame is transparent');
    expect(
      first[_originX] / _pixelRatio,
      closeTo(_matchedOrigin(sourceCentre, topLeft, first[_scale]).dx, 1e-9),
      reason: 'the first frame now starts on the neighbour',
    );
    final masked = List.of(first)
      ..[_originX] = 0
      ..[glassUniformCount + 12] = 0;
    expect(
      {
        'first': _digest([masked]),
        'enter': _digest(entering.skip(1).take(45)),
        'exit': _digest(entering.skip(46)),
        'source': _digest(source),
      },
      {
        'first': '57fef570',
        'enter': 'f7be2755',
        'exit': '127cc28d',
        'source': '491e3079',
      },
    );
  });

  testWidgets('a moving neighbour sets the origin from its frame', (
    tester,
  ) async {
    await tester.pumpWidget(_app(false, 0));
    await tester.pumpWidget(_app(true, 8));
    for (var frame = 2; frame < 14; frame++) {
      await tester.pumpWidget(
        _app(true, 8.0 * frame),
        duration: const Duration(milliseconds: 16),
      );
      final packet = _surface(_entering).uniforms();
      final expected = _matchedOrigin(
        tester.getCenter(find.byKey(_source)),
        tester.getTopLeft(find.byKey(_entering)),
        packet[_scale],
      );
      expect(packet[_originX] / _pixelRatio, closeTo(expected.dx, 1e-9));
      expect(packet[_originY] / _pixelRatio, closeTo(expected.dy, 1e-9));
    }
  });
}
