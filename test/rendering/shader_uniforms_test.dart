import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/shader_uniforms.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';

const Map<PrismUniformLayout, String> _shaders = {
  PrismUniformLayout.glass: 'glass',
  PrismUniformLayout.batch: 'glass_batch',
  PrismUniformLayout.merge: 'glass_merge',
  PrismUniformLayout.edgeBlur: 'edge_blur',
  PrismUniformLayout.tabContent: 'tab_content',
  PrismUniformLayout.refresh: 'refresh',
};

const _floats = {'float': 1, 'vec2': 2, 'vec3': 3, 'vec4': 4};

List<(String, int)> _declared(String shader) => [
  for (final match in RegExp(
    r'^uniform\s+(\w+)\s+(\w+)(?:\[(\d+)\])?\s*;',
    multiLine: true,
  ).allMatches(File('shaders/$shader.frag').readAsStringSync()))
    if (_floats[match[1]] case final floats?)
      (match[2]!, floats * int.parse(match[3] ?? '1')),
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('each layout lists its shader float uniforms in declaration order', () {
    for (final MapEntry(key: layout, value: shader) in _shaders.entries) {
      expect(layout.uniforms, _declared(shader), reason: shader);
    }
  });

  test('every packed float resolves by name to the slot the engine reads '
      'at that index', () async {
    for (final MapEntry(key: layout, value: name) in _shaders.entries) {
      final program = await ui.FragmentProgram.fromAsset('shaders/$name.frag');
      final shader = program.fragmentShader();
      final misplaced = [
        for (var i = 0; i < layout.length; i++)
          if (layout.slot(shader, i).shaderIndex != i) i,
      ];
      expect(misplaced, isEmpty, reason: name);
      expect(() => layout.slot(shader, layout.length), throwsRangeError);
      shader.dispose();
    }
  });

  test('the packets sent to the glass shaders fit their layouts', () {
    expect(glassUniformCount, PrismUniformLayout.glass.length);
    expect(
      mergeHeaderUniformCount + mergeMaxMembers * mergeMemberStride,
      PrismUniformLayout.merge.length,
    );
    expect(
      batchMaxLenses * batchLensStride,
      lessThanOrEqualTo(PrismUniformLayout.batch.uniforms.last.$2),
    );
  });
}
