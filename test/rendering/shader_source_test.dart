import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

const _allFragmentShaders = [
  'frost_fill',
  'edge_blur',
  'glass',
  'glass_batch',
  'glass_merge',
  'refresh',
  'tab_content',
];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('OpenGL ES y-flips skip top-down Impeller targets', () {
    final flip = RegExp(r'\b1(\.0*)?\s*-\s*\w+\.y\b');
    for (final file in Directory('shaders').listSync().whereType<File>()) {
      final open = <String>[];
      for (final line in file.readAsLinesSync().map((line) => line.trim())) {
        if (line.startsWith('#if')) open.add(line);
        if (line.startsWith('#endif')) open.removeLast();
        if (flip.hasMatch(line) &&
            open.any((d) => d.contains('IMPELLER_TARGET_OPENGLES'))) {
          expect(
            open,
            contains('#ifndef IMPELLER_OPENGLES_UNFLIPPED_DEPRECATED'),
            reason: file.path,
          );
        }
      }
    }
  });

  test(
    'every fragment shader stays under OpenGL ES 3.0 224 vec4 uniform floor',
    () {
      final uniformDecl = RegExp(
        r'^uniform\s+(float|vec2|vec3|vec4)\s+(\w+)(?:\[(\d+)\])?\s*;',
        multiLine: true,
      );
      for (final name in _allFragmentShaders) {
        final source = File('shaders/$name.frag').readAsStringSync();
        var vec4Count = 0;
        for (final match in uniformDecl.allMatches(source)) {
          final arrayLen = int.parse(match[3] ?? '1');
          vec4Count += arrayLen;
        }
        expect(
          vec4Count,
          lessThanOrEqualTo(224),
          reason: '$name.frag uses $vec4Count vec4 uniform slots (> 224)',
        );
      }
    },
  );

  test('batch and merge shaders do not declare uninitialized u_curve', () {
    for (final name in ['glass_batch', 'glass_merge']) {
      final source = File('shaders/$name.frag').readAsStringSync();
      expect(source, isNot(contains('u_curve')), reason: '$name.frag');
      expect(source, isNot(contains('PRISM_HAS_CURVE')), reason: '$name.frag');
    }
    for (final name in ['glass', 'tab_content']) {
      final source = File('shaders/$name.frag').readAsStringSync();
      expect(source, contains('#define PRISM_HAS_CURVE'), reason: '$name.frag');
    }
  });

  test('pow() calls clamp non-constant bases strictly above zero', () {
    final powCall = RegExp(r'\bpow\s*\(([^,]+),');
    final positiveConstant = RegExp(r'^\s*0*\.[0-9]*[1-9][0-9]*\s*$');
    final zeroFloor = RegExp(
      r'max\s*\([^,]+,\s*(?:vec\d\s*\()?\s*0+\.?0*\s*\)?',
    );
    for (final file in Directory('shaders').listSync().whereType<File>()) {
      final source = file.readAsStringSync();
      for (final match in powCall.allMatches(source)) {
        final base = match[1]!.trim();
        if (positiveConstant.hasMatch(base)) continue;
        expect(
          base,
          contains('max('),
          reason: '${file.path}: unguarded pow($base, ...)',
        );
        expect(
          zeroFloor.hasMatch(base),
          isFalse,
          reason: '${file.path}: pow($base, ...) allows 0.0 base',
        );
      }
    }
  });

  test('all 7 fragment shaders compile and load via FragmentProgram', () async {
    for (final name in _allFragmentShaders) {
      final program = await ui.FragmentProgram.fromAsset('shaders/$name.frag');
      program.fragmentShader().dispose();
    }
  });
}
