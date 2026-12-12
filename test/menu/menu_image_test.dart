import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/menu/menu_wire.dart';
import 'package:liquid_prism/testing.dart';
import 'package:material_ui/material_ui.dart';

final Uint8List _pixelPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8'
  'z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

void main() {
  setUp(PrismTesting.reset);

  test('PrismMenuImage encodes wire payload with bytes and templated flag', () {
    final plain = PrismMenuImage(_pixelPng);
    expect(menuIconToWire(plain), {
      'kind': 'image',
      'bytes': _pixelPng,
      'templated': false,
    });

    final templated = PrismMenuImage(_pixelPng, templated: true);
    expect(menuIconToWire(templated), {
      'kind': 'image',
      'bytes': _pixelPng,
      'templated': true,
    });
  });

  test('PrismMenuImage implements value equality and hashCode', () {
    final copyBytes = Uint8List.fromList(_pixelPng);
    final otherBytes = Uint8List.fromList([1, 2, 3, 4]);
    final a = PrismMenuImage(_pixelPng);
    final b = PrismMenuImage(copyBytes);
    final templated = PrismMenuImage(_pixelPng, templated: true);
    final different = PrismMenuImage(otherBytes);

    expect(a, equals(b));
    expect(a.hashCode, equals(b.hashCode));
    expect(a, isNot(equals(templated)));
    expect(a, isNot(equals(different)));
  });

  test('PrismMenuImage reports bytes and templated in diagnostics', () {
    final plainBuilder = DiagnosticPropertiesBuilder();
    PrismMenuImage(_pixelPng).debugFillProperties(plainBuilder);
    expect(plainBuilder.properties.any((p) => p.name == 'bytes'), isTrue);
    expect(
      plainBuilder.properties.where((p) => p.name == 'templated').single.value,
      isFalse,
    );

    final templatedBuilder = DiagnosticPropertiesBuilder();
    PrismMenuImage(
      _pixelPng,
      templated: true,
    ).debugFillProperties(templatedBuilder);
    expect(
      templatedBuilder.properties
          .where((p) => p.name == 'templated')
          .single
          .toDescription(),
      'templated',
    );
  });

  testWidgets('fallback menu renders PrismMenuImage as Image.memory', (
    tester,
  ) async {
    PrismTesting.setMenuPlatform(PrismFakeMenuPlatform(nativeMenus: false));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => prismMenus.show<void>(
                context: context,
                menu: PrismMenu(
                  children: [
                    PrismMenuAction<void>(
                      title: 'Stamp',
                      icon: PrismMenuImage(_pixelPng, templated: true),
                    ),
                    PrismMenuAction<void>(
                      title: 'Erase',
                      destructive: true,
                      icon: PrismMenuImage(_pixelPng),
                    ),
                  ],
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final images = tester.widgetList<Image>(find.byType(Image)).toList();
    expect(images, hasLength(2));
    expect(images[0].width, 18);
    expect(images[0].height, 18);
    expect(images[0].color, isNull);
    expect(images[1].color, isNotNull);
    await prismMenus.dismiss();
    await tester.pumpAndSettle();
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    expect(tester.takeException(), isNull);
  });
}
