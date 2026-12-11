import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart'
    show
        batchLensStride,
        mergeMemberStride,
        writeBatchLensUniforms,
        writeMergeMemberUniforms;
import 'package:liquid_prism/src/rendering/prism_display.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/shader_uniforms.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';

late ui.FragmentProgram _program;

RenderPrismSurface _surface({
  PrismGlass glass = PrismGlass.regular,
  ui.Brightness brightness = ui.Brightness.light,
  PrismRole role = PrismRole.button,
  PrismShape shape = PrismShape.capsule,
  Size size = const Size(60, 48),
  List<FrostPass> frost = const [],
  double bleed = 0,
  bool sizedLens = false,
  double press = 0,
  double presence = 1,
  double pixelRatio = 3,
}) {
  final recipe = PrismRecipe.resolve(
    glass,
    brightness,
    role,
    customOptics: false,
  ).withPresence(presence);
  return RenderPrismSurface(
    _program.fragmentShader(),
    recipe.optics(shape.radius),
    shape,
    recipe,
    frost,
    bleed,
    sizedLens,
    press,
    pixelRatio,
    null,
  )..layout(BoxConstraints.tight(size));
}

Matrix4 _at(double x, double y) => Matrix4.translationValues(x, y, 0);

typedef _Packet = List<double> Function(RenderPrismSurface, Matrix4);

/// One packet per representative frame: static, pressed, stretched, entering,
/// frosted, lens, HDR and transformed surfaces.
Map<String, List<double>> _frames(_Packet packet) {
  final frames = <String, List<double>>{};
  frames['static'] = packet(_surface(), Matrix4.identity());
  frames['offset'] = packet(_surface(), _at(12.5, 340.25));
  frames['rotated'] = packet(
    _surface(),
    _at(80, 120)..multiply(Matrix4.rotationZ(.1)),
  );
  frames['scaled'] = packet(
    _surface(pixelRatio: 2),
    _at(4, 9)..scaleByDouble(.8, .8, 1, 1),
  );
  for (final press in [.35, 1.0]) {
    frames['pressed $press'] = packet(_surface(press: press), _at(20, 30));
  }
  for (final presence in [0.0, .4, .9]) {
    frames['entering $presence'] = packet(
      _surface(presence: presence),
      _at(20, 30),
    );
  }
  for (final (scaleX, scaleY, dx) in [(1.12, .9, 3.0), (.85, 1.1, -6.0)]) {
    final stretched = _surface()
      ..held = PrismStretchTransform(
        scaleX: scaleX,
        scaleY: scaleY,
        offset: Offset(dx, -2),
      )
      ..resolveStretch();
    frames['stretched $scaleX'] = packet(
      stretched,
      stretched.glassTransform(_at(40, 50)),
    );
  }
  for (final brightness in ui.Brightness.values) {
    frames['frosted ${brightness.name}'] = packet(
      _surface(
        brightness: brightness,
        role: PrismRole.surface,
        shape: const PrismShape.rect(cornerRadius: 18),
        size: const Size(200, 120),
        frost: const [
          FrostPass(16, depthFade: true),
          FrostPass.fill(16, .5, BlendMode.lighten),
          FrostPass.fill(16, .25),
        ],
        bleed: .7,
        sizedLens: true,
      ),
      _at(10, 200),
    );
  }
  frames['clear tint'] = packet(
    _surface(glass: PrismGlass.clear.tint(const Color(0x80FF2D55))),
    _at(5, 5),
  );
  frames['tab lens'] = packet(
    _surface(role: PrismRole.tabLens, size: const Size(96, 56)),
    _at(30, 700),
  );
  PrismDisplay.headroom.value = 1.3;
  frames['hdr'] = packet(_surface(), _at(20, 30));
  PrismDisplay.headroom.value = 1;
  return frames;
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

List<double> _batchLens(List<double> scalar) {
  final lens = Float64List(batchLensStride);
  writeBatchLensUniforms(
    lens,
    0,
    const Rect.fromLTRB(10, 20, 70, 68),
    3,
    scalar,
  );
  return lens;
}

List<double> _mergeMember(List<double> scalar) {
  final member = Float64List(mergeMemberStride);
  writeMergeMemberUniforms(member, 0, scalar);
  return member;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    _program = await ui.FragmentProgram.fromAsset('shaders/glass.frag');
  });

  test('glass packets keep the values they had before the buffers were '
      'reused', () {
    final frames = _frames((surface, transform) => surface.uniforms(transform));
    expect(
      {
        for (final MapEntry(:key, :value) in frames.entries)
          key: _digest([value]),
        'batch': _digest(frames.values.map(_batchLens)),
        'merge': _digest(frames.values.map(_mergeMember)),
      },
      {
        'static': '04b3fbad',
        'offset': '4dcdeaa7',
        'rotated': 'eec5b309',
        'scaled': 'd646f01f',
        'pressed 0.35': 'a0eb8857',
        'pressed 1.0': '49f82084',
        'entering 0.0': '400b9905',
        'entering 0.4': '1b7bcefb',
        'entering 0.9': '8fc97b76',
        'stretched 1.12': '57514730',
        'stretched 0.85': 'ca3587eb',
        'frosted dark': 'd82c0871',
        'frosted light': 'c0000f45',
        'clear tint': '86cd31d9',
        'tab lens': '9c2e5412',
        'hdr': 'e2fb16ce',
        'batch': 'cfd59ef2',
        'merge': '51dc1e1f',
      },
    );
  });

  test('the packet sent each frame fills every slot with the value '
      'uniforms() reports', () {
    final expected = _frames(
      (surface, transform) => Float32List.fromList(surface.uniforms(transform)),
    );
    final sent = _frames((surface, transform) {
      final packet = Float32List(glassUniformCount)
        ..fillRange(0, glassUniformCount, double.nan);
      surface.writeUniforms(packet, transform);
      return packet;
    });
    for (final MapEntry(:key, :value) in sent.entries) {
      expect(
        (value as Float32List).buffer.asUint32List(),
        (expected[key]! as Float32List).buffer.asUint32List(),
        reason: key,
      );
    }
  });

  group('PrismUniformPacket', () {
    test('sends a shader only the slots that changed', () {
      final packet = PrismUniformPacket(PrismUniformLayout.glass);
      final shader = _program.fragmentShader();
      for (var i = 0; i < 8; i++) {
        packet.values[i] = i * 1.5;
      }
      expect(packet.send(shader, 8), isTrue, reason: 'a new shader');
      expect(packet.send(shader, 8), isFalse, reason: 'nothing changed');
      packet.values[5] = 9;
      expect(packet.send(shader, 8), isTrue);
      expect(packet.send(shader, 8), isFalse);
      packet.values[5] = 5 * 1.5;
      expect(packet.send(shader, 8), isTrue, reason: 'reverting is a change');
      packet.values[1] = 42;
      expect(
        packet.send(shader, 8),
        isFalse,
        reason: 'the engine owns the first two floats',
      );
      packet.values[7] = 3;
      expect(packet.send(shader, 6), isFalse, reason: 'past the length');
      expect(packet.send(_program.fragmentShader(), 6), isTrue);
    });

    test('tells a negative zero from zero', () {
      final packet = PrismUniformPacket(PrismUniformLayout.glass);
      final shader = _program.fragmentShader();
      packet.send(shader, 4);
      packet.values[3] = -0.0;
      expect(packet.send(shader, 4), isTrue);
    });
  });
}
