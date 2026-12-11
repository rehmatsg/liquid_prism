import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

List<String> describe(Diagnosticable value) => [
  for (final property in value.toDiagnosticsNode().getProperties())
    if (!property.isFiltered(DiagnosticLevel.info)) property.toString(),
];

void main() {
  group('value classes', () {
    test('an empty theme prints no properties', () {
      expect(describe(const PrismThemeData()), isEmpty);
      expect(const PrismThemeData().toString(), isNot(contains('Instance of')));
    });

    test('a theme shows the fields it sets and their nested styles', () {
      const theme = PrismThemeData(
        tint: Color(0xFF007AFF),
        blur: 4,
        reduceTransparency: false,
        button: PrismButtonStyle(iconSize: 20),
      );
      expect(describe(theme), [
        'tint: ${const Color(0xFF007AFF)}',
        'blur: 4.0',
        'reduceTransparency: false',
        startsWith('button: PrismButtonStyle#'),
      ]);
      expect(
        theme.toDiagnosticsNode().toStringDeep(),
        contains('iconSize: 20.0'),
      );
    });

    test('a button style shows only the overrides it sets', () {
      expect(describe(const PrismButtonStyle()), isEmpty);
      expect(
        describe(
          const PrismButtonStyle(
            variant: PrismButtonVariant.prominent,
            spacing: 0,
            foregroundColor: Color(0x00000000),
          ),
        ),
        [
          'variant: prominent',
          'spacing: 0.0',
          'foregroundColor: ${const Color(0x00000000)}',
        ],
      );
    });

    test('optics hide their defaults and show each changed parameter', () {
      final defaults = describe(PrismOptics.clear);
      expect(defaults, hasLength(1));
      expect(defaults.single, startsWith('tint: '));
      expect(
        describe(const PrismOptics(frost: 4)),
        containsAll(['frost: 4.0', startsWith('tint: ')]),
      );
    });

    test('control motion lists only the springs it overrides', () {
      expect(describe(const PrismControlMotion()), isEmpty);
      expect(describe(const PrismControlMotion(maxStretch: 0.08)), [
        'maxStretch: 0.08',
      ]);
    });

    test('motion lists only the fields it overrides', () {
      expect(describe(const PrismMotion()), isEmpty);
      expect(describe(const PrismMotion(dragProjection: 0)), [
        'dragProjection: 0.0',
      ]);
    });

    test('shapes and sealed menu elements describe their kind', () {
      expect(
        describe(PrismShape.circle),
        containsAll(['isCircle: true', startsWith('contour: ')]),
      );
      const PrismMenuElement action = PrismMenuAction<int>(
        title: 'Delete',
        value: 3,
        destructive: true,
        enabled: false,
      );
      expect(
        describe(action),
        containsAll(['value: 3', 'title: "Delete"', 'destructive', 'disabled']),
      );
      expect(describe(const PrismMenuDivider()), isEmpty);
    });
  });

  group('widgets', () {
    test('a slider shows its value, range and callbacks', () {
      final slider = PrismSlider(value: 0.25, max: 2, onChanged: (_) {});
      expect(describe(slider), ['value: 0.25', 'max: 2.0', 'has onChanged']);
    });

    test('a switch shows its state and style', () {
      final described = describe(
        const PrismSwitch(
          value: true,
          onChanged: null,
          style: PrismSwitchStyle(width: 60),
        ),
      );
      expect(described.first, 'value: on');
      expect(described.last, contains('width: 60.0'));
    });

    test('a scaffold shows its behaviour but not its content', () {
      final described = describe(
        const PrismScaffold(
          title: Text('Inbox'),
          sheet: true,
          scrollEdge: false,
          body: SizedBox(),
        ),
      );
      expect(described, containsAll(['sheet', 'scrollEdge: false']));
      expect(described.join(), isNot(contains('Inbox')));
    });
  });
}
