import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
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
}
