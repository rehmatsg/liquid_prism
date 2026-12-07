import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart'
    show
        mergeHeaderUniformCount,
        mergeMaxMembers,
        mergeMemberStride,
        writeMergeMemberUniforms;
import 'package:liquid_prism/src/rendering/superellipse.dart'
    show superellipseUniformCount;
import 'package:liquid_prism/src/rendering/surface_render.dart'
    show glassUniformCount;

import '../support/rendering.dart';

void main() {
  test(
    'glass_merge.frag uniform ABI agrees with Dart merge packing constants',
    () {
      final source = File('shaders/glass_merge.frag').readAsStringSync();
      final uniformPattern = RegExp(
        r'uniform\s+(float|vec2|vec4)\s+\w+(?:\[(\d+)\])?;',
      );
      var totalFloats = 0;
      int? memberVec4s;
      for (final match in uniformPattern.allMatches(source)) {
        final type = match.group(1)!;
        final count = match.group(2) == null ? 1 : int.parse(match.group(2)!);
        final width = type == 'float' ? 1 : (type == 'vec2' ? 2 : 4);
        totalFloats += width * count;
        if (match.group(0)!.contains('u_members')) {
          memberVec4s = count;
        }
      }
      final strideMatch = RegExp(r'u_members\[i \* (\d+)').firstMatch(source);
      expect(strideMatch, isNotNull);
      final vec4Stride = int.parse(strideMatch!.group(1)!);
      expect(vec4Stride * 4, mergeMemberStride);
      expect(memberVec4s, mergeMaxMembers * vec4Stride);
      expect(
        totalFloats,
        mergeHeaderUniformCount + mergeMaxMembers * mergeMemberStride,
      );

      final scalar = [for (var i = 0; i < glassUniformCount; i++) i * 1.0];
      final out = List<double>.filled(mergeMemberStride + 2, -1);
      writeMergeMemberUniforms(out, 1, scalar);
      expect(out.first, -1, reason: 'nothing before the member');
      expect(out.last, -1, reason: 'nothing past the member');
      final packed = out.sublist(1, mergeMemberStride + 1);
      expect(packed.sublist(0, 4), [2, 3, 4, 5]);
      expect(packed.sublist(4, 8), [6, 7, 8, 9]);
      expect(packed.sublist(8, 12), [22, 43, 10, 11]);
      expect(packed.sublist(20, 24), [26, 27, 28, 29]);
      const derivedStart = 46 + superellipseUniformCount;
      expect(
        packed.sublist(40, 44),
        scalar.sublist(derivedStart + 16, derivedStart + 20),
      );
      expect(
        packed.sublist(44, 48),
        scalar.sublist(derivedStart + 20, derivedStart + 24),
      );
      expect(packed[48], 1 - scalar[44]);
      expect(packed[49], scalar[derivedStart + 9]);
      expect(packed[50], scalar[12]);
    },
  );

  testWidgets(
    'PrismGroup spacing defaults to 8, updates cleanly, and preserves taps',
    (tester) async {
      var taps = 0;
      Widget harness(double spacing) => glassHarness(
        imageKey: GlobalKey(),
        child: PrismGroup(
          spacing: spacing,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrismButton(
                label: 'Left',
                onPressed: () => taps++,
                style: PrismButtonStyle(
                  glass: PrismGlass.regular.tint(const Color(0xFF007AFF)),
                ),
                child: const SizedBox(width: 48, height: 48),
              ),
              const SizedBox(width: 8),
              PrismButton(
                label: 'Right',
                onPressed: () => taps += 10,
                style: PrismButtonStyle(
                  glass: PrismGlass.regular.tint(const Color(0xFFFF2D55)),
                ),
                child: const SizedBox(width: 48, height: 48),
              ),
            ],
          ),
        ),
      );

      expect(const PrismGroup(child: SizedBox.shrink()).spacing, 8);

      await tester.pumpWidget(harness(40));
      await tester.tap(find.bySemanticsLabel('Left'));
      await tester.tap(find.bySemanticsLabel('Right'));
      await tester.pumpAndSettle();
      expect(taps, 11);

      await tester.pumpWidget(harness(0));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
