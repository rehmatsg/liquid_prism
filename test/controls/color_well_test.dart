import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/controls/color_picker_bridge.dart';
import 'package:liquid_prism/testing.dart';

import '../support/rendering.dart';

final class FakeColorPicker extends ColorPickerPlatform {
  bool accept = true;
  bool available = true;
  final List<({String id, Map<String, Object?> request})> presents = [];
  final List<String> dismissals = [];
  final _events = StreamController<ColorPickerEvent>.broadcast();

  String get lastId => presents.last.id;

  @override
  bool get isAvailable => available;

  void emit(ColorPickerEventKind kind, Color color, {String? id}) => _events
      .add(ColorPickerEvent(kind: kind, pickerId: id ?? lastId, color: color));

  @override
  Future<bool> present(String pickerId, Map<String, Object?> request) async {
    presents.add((id: pickerId, request: request));
    return accept;
  }

  @override
  Future<bool> dismiss(String pickerId) async {
    dismissals.add(pickerId);
    return true;
  }

  @override
  Stream<ColorPickerEvent> get events => _events.stream;
}

final ios = TargetPlatformVariant.only(TargetPlatform.iOS);

void main() {
  late FakeColorPicker picker;

  setUp(() {
    PrismTesting.reset();
    ColorPickerPlatform.instance = picker = FakeColorPicker();
  });

  const blue = Color(0xFF0088FF);
  const red = Color(0xFFFF3B30);

  Widget app(Widget child, {Brightness brightness = Brightness.light}) =>
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(),
          child: PrismTheme(
            data: PrismThemeData(brightness: brightness),
            child: Center(child: child),
          ),
        ),
      );

  group('wire colors', () {
    test('round-trip sRGB colors unchanged', () {
      for (final color in const [
        blue,
        Color(0x80FF3B30),
        Color(0x00000000),
        Color(0xFFFFFFFF),
      ]) {
        expect(colorFromWire(colorToWire(color)), color);
      }
    });

    test('keep wide-gamut colors as extended sRGB', () {
      const p3 = Color.from(
        alpha: 1,
        red: 1,
        green: 0,
        blue: 0,
        colorSpace: ui.ColorSpace.displayP3,
      );
      final wire = colorToWire(p3);
      expect(wire[0], greaterThan(1));
      expect(wire[1], lessThan(0));
      final decoded = colorFromWire(wire)!;
      expect(decoded.colorSpace, ui.ColorSpace.extendedSRGB);
      expect(decoded.r, closeTo(wire[0], 1e-6));
    });

    test('reject malformed components and events', () {
      expect(colorFromWire(null), isNull);
      expect(colorFromWire([1, 0, 0]), isNull);
      expect(colorFromWire([1, 0, 'x', 1]), isNull);
      expect(
        ColorPickerEvent.fromMap({
          'event': 'changed',
          'pickerId': 'p',
          'color': [0, .5, 1, 1],
        }),
        const ColorPickerEvent(
          kind: ColorPickerEventKind.changed,
          pickerId: 'p',
          color: Color.from(alpha: 1, red: 0, green: .5, blue: 1),
        ),
      );
      expect(
        ColorPickerEvent.fromMap({
          'event': 'opened',
          'pickerId': 'p',
          'color': [0, 0, 0, 1],
        }),
        isNull,
      );
      expect(
        ColorPickerEvent.fromMap({'event': 'dismissed', 'pickerId': 'p'}),
        isNull,
      );
    });
  });

  testWidgets(
    'a tap presents the native picker and reports changes until dismissal',
    (tester) async {
      final changes = <Color>[];
      final ends = <Color>[];
      await tester.pumpWidget(
        app(
          PrismColorWell(
            color: blue,
            title: 'Accent',
            supportsAlpha: false,
            onChanged: changes.add,
            onChangeEnd: ends.add,
          ),
          brightness: Brightness.dark,
        ),
      );
      await tester.tap(find.byType(PrismColorWell));
      await tester.pump();

      expect(picker.presents, hasLength(1));
      final request = picker.presents.single.request;
      final bounds = tester.getRect(
        find.descendant(
          of: find.byType(PrismColorWell),
          matching: find.byType(CustomPaint),
        ),
      );
      expect(request, {
        'color': colorToWire(blue),
        'supportsAlpha': false,
        'title': 'Accent',
        'anchor': {
          'type': 'rect',
          'x': bounds.left,
          'y': bounds.top,
          'width': bounds.width,
          'height': bounds.height,
        },
        'appearance': 'dark',
      });
      expect(bounds.size, const Size.square(28));

      picker.emit(ColorPickerEventKind.changed, red);
      await tester.pump();
      picker.emit(ColorPickerEventKind.changed, red.withValues(alpha: .5));
      await tester.pump();
      expect(changes, [red, red.withValues(alpha: .5)]);
      expect(ends, isEmpty);

      picker.emit(ColorPickerEventKind.dismissed, red);
      await tester.pump();
      expect(ends, [red]);

      picker
        ..emit(ColorPickerEventKind.changed, blue)
        ..emit(ColorPickerEventKind.dismissed, blue);
      await tester.pump();
      expect(changes, hasLength(2));
      expect(ends, [red]);
    },
    variant: ios,
  );

  testWidgets('removing the well closes its picker and stops its callbacks', (
    tester,
  ) async {
    final changes = <Color>[];
    await tester.pumpWidget(
      app(PrismColorWell(color: blue, onChanged: changes.add)),
    );
    await tester.tap(find.byType(PrismColorWell));
    await tester.pump();
    final id = picker.lastId;

    await tester.pumpWidget(app(const SizedBox()));
    expect(picker.dismissals, [id]);
    expect(ColorPickerEngine.instance.isPresented, isFalse);

    picker.emit(ColorPickerEventKind.changed, red, id: id);
    await tester.pump();
    expect(changes, isEmpty);
  }, variant: ios);

  testWidgets('disabling the well closes its picker', (tester) async {
    Widget well(ValueChanged<Color>? onChanged) =>
        app(PrismColorWell(color: blue, onChanged: onChanged));
    await tester.pumpWidget(well((_) {}));
    await tester.tap(find.byType(PrismColorWell));
    await tester.pump();

    await tester.pumpWidget(well(null));
    expect(picker.dismissals, [picker.lastId]);

    await tester.tap(find.byType(PrismColorWell));
    await tester.pump();
    expect(picker.presents, hasLength(1));
    expect(find.byType(ColorFiltered), findsOneWidget);
  }, variant: ios);

  testWidgets(
    "a second well ends the first one's session with its last color",
    (tester) async {
      final first = <Color>[];
      final second = <Color>[];
      await tester.pumpWidget(
        app(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrismColorWell(
                key: const ValueKey('first'),
                color: blue,
                onChanged: (_) {},
                onChangeEnd: first.add,
              ),
              PrismColorWell(
                key: const ValueKey('second'),
                color: red,
                onChanged: (_) {},
                onChangeEnd: second.add,
              ),
            ],
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('first')));
      await tester.pump();
      final firstId = picker.lastId;
      picker.emit(ColorPickerEventKind.changed, red);
      await tester.pump();

      await tester.tap(find.byKey(const ValueKey('second')));
      await tester.pump();
      expect(first, [red]);
      expect(picker.lastId, isNot(firstId));

      picker.emit(ColorPickerEventKind.dismissed, blue, id: firstId);
      await tester.pump();
      expect(first, [red]);
      expect(second, isEmpty);
    },
    variant: ios,
  );

  testWidgets('falls back to the callback when the native picker is refused', (
    tester,
  ) async {
    picker.accept = false;
    var fallbacks = 0;
    await tester.pumpWidget(
      app(
        PrismColorWell(
          color: blue,
          onChanged: (_) {},
          fallback: () => fallbacks++,
        ),
      ),
    );
    await tester.tap(find.byType(PrismColorWell));
    await tester.pump();
    expect(picker.presents, hasLength(1));
    expect(fallbacks, 1);
    expect(ColorPickerEngine.instance.isPresented, isFalse);
  }, variant: ios);

  testWidgets('an unavailable picker runs the fallback without presenting', (
    tester,
  ) async {
    picker.available = false;
    var fallbacks = 0;
    await tester.pumpWidget(
      app(
        PrismColorWell(
          color: blue,
          onChanged: (_) {},
          fallback: () => fallbacks++,
        ),
      ),
    );
    await tester.tap(find.byType(PrismColorWell));
    await tester.pump();
    expect(fallbacks, 1);
    expect(picker.presents, isEmpty);

    await tester.pumpWidget(
      app(PrismColorWell(color: blue, onChanged: (_) {})),
    );
    await tester.tap(find.byType(PrismColorWell));
    await tester.pump();
    expect(picker.presents, isEmpty);
  });

  testWidgets('off iOS the plugin bridge is never called', (tester) async {
    PrismTesting.reset();
    final calls = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('liquid_prism/color_picker'),
      (call) async {
        calls.add(call);
        return {'accepted': true};
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('liquid_prism/color_picker'),
        null,
      ),
    );
    var fallbacks = 0;
    await tester.pumpWidget(
      app(
        PrismColorWell(
          color: blue,
          onChanged: (_) {},
          fallback: () => fallbacks++,
        ),
      ),
    );
    await tester.tap(find.byType(PrismColorWell));
    await tester.pump();
    expect(fallbacks, 1);
    expect(calls, isEmpty);
  });

  testWidgets('off iOS without a fallback the well is disabled', (
    tester,
  ) async {
    PrismTesting.reset();
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      app(PrismColorWell(color: blue, title: 'Accent', onChanged: (_) {})),
    );
    final data = tester
        .getSemantics(find.byType(PrismColorWell))
        .getSemanticsData();
    expect(data.flagsCollection.isEnabled, ui.Tristate.isFalse);
    expect(data.hasAction(SemanticsAction.tap), isFalse);
    handle.dispose();
  });

  testWidgets('a tap just outside the swatch still opens the picker', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(PrismColorWell(color: blue, onChanged: (_) {})),
    );
    final swatch = tester.getRect(
      find.descendant(
        of: find.byType(PrismColorWell),
        matching: find.byType(CustomPaint),
      ),
    );
    await tester.tapAt(swatch.centerRight + const Offset(6, 0));
    await tester.pump();
    expect(picker.presents, hasLength(1));
  }, variant: ios);

  testWidgets('without a title or label the well still has a name', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      app(PrismColorWell(color: blue, onChanged: (_) {})),
    );
    final label = tester
        .getSemantics(find.byType(PrismColorWell))
        .getSemanticsData()
        .label;
    expect(label, isNotEmpty);
    handle.dispose();
  });

  testWidgets('is one button whose value describes the color', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      app(PrismColorWell(color: blue, title: 'Accent', onChanged: (_) {})),
    );
    SemanticsData semantics() =>
        tester.getSemantics(find.byType(PrismColorWell)).getSemanticsData();
    expect(semantics().label, 'Accent');
    expect(semantics().value, '#0088FF');
    expect(semantics().flagsCollection.isButton, isTrue);
    expect(semantics().hasAction(SemanticsAction.tap), isTrue);

    await tester.pumpWidget(
      app(
        PrismColorWell(
          color: blue.withValues(alpha: .5),
          label: 'Highlight',
          title: 'Accent',
          onChanged: null,
        ),
      ),
    );
    expect(semantics().label, 'Highlight');
    expect(semantics().value, '#0088FF, 50% opacity');
    expect(semantics().hasAction(SemanticsAction.tap), isFalse);
    handle.dispose();
  }, variant: ios);

  testWidgets('takes its geometry from the theme and its own style', (
    tester,
  ) async {
    await tester.pumpWidget(
      app(
        PrismTheme(
          data: const PrismThemeData(
            colorWell: PrismColorWellStyle(size: 36, ringWidth: 4),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrismColorWell(
                key: const ValueKey('themed'),
                color: blue,
                onChanged: (_) {},
              ),
              PrismColorWell(
                key: const ValueKey('local'),
                color: blue,
                onChanged: (_) {},
                style: const PrismColorWellStyle(size: 44),
              ),
            ],
          ),
        ),
      ),
    );
    Size swatch(String key) => tester.getSize(
      find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(CustomPaint),
      ),
    );
    expect(swatch('themed'), const Size.square(36));
    expect(swatch('local'), const Size.square(44));
  });

  test('PrismColorWellStyle merges, copies and compares by value', () {
    const base = PrismColorWellStyle(size: 30, ringWidth: 2);
    expect(
      base.merge(const PrismColorWellStyle(ringWidth: 0, ringGap: 1)),
      const PrismColorWellStyle(size: 30, ringWidth: 0, ringGap: 1),
    );
    expect(base.merge(null), base);
    expect(
      base.copyWith(ringGap: 3),
      const PrismColorWellStyle(size: 30, ringWidth: 2, ringGap: 3),
    );
    expect(
      base.hashCode,
      const PrismColorWellStyle(size: 30, ringWidth: 2).hashCode,
    );
    expect(base, isNot(const PrismColorWellStyle(size: 30)));
    expect(
      const PrismThemeData(colorWell: base)
          .merge(
            const PrismThemeData(colorWell: PrismColorWellStyle(ringGap: 1)),
          )
          .colorWell,
      const PrismColorWellStyle(size: 30, ringWidth: 2, ringGap: 1),
    );
  });

  testWidgets('paints the color inside a hue ring, over a checkerboard', (
    tester,
  ) async {
    final key = GlobalKey();
    Future<List<List<int>>> paint(Color color) async {
      await tester.pumpWidget(
        glassHarness(
          imageKey: key,
          background: const Color(0xFF000000),
          child: PrismColorWell(
            color: color,
            onChanged: (_) {},
            fallback: () {},
            style: const PrismColorWellStyle(size: 40),
          ),
        ),
      );
      return await pixelsAt(tester, key, const [
        Offset(120, 80),
        Offset(124, 80),
        Offset(120, 61.5),
      ]);
    }

    final opaque = await paint(blue);
    expect(opaque[0], [0, 136, 255, 255]);
    expect(opaque[2][0], greaterThan(200));
    expect(opaque[2][2], lessThan(60));

    final clear = await paint(const Color(0x00000000));
    expect([clear[0][0], clear[1][0]], [255, 204]);
  });
}
