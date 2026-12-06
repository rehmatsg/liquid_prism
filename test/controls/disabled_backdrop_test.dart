import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';
import 'package:liquid_prism/src/controls/control_lens.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';

import '../support/rendering.dart';

bool _isolates(Layer layer) => switch (layer) {
  OpacityLayer(:final alpha) => alpha != null && alpha < 255,
  ImageFilterLayer() ||
  ShaderMaskLayer() ||
  ColorFilterLayer() ||
  BackdropFilterLayer() => true,
  ClipRectLayer(:final clipBehavior) ||
  ClipRRectLayer(:final clipBehavior) ||
  ClipRSuperellipseLayer(:final clipBehavior) ||
  ClipPathLayer(
    :final clipBehavior,
  ) => clipBehavior == Clip.antiAliasWithSaveLayer,
  _ => false,
};

Layer? _isolatingAncestor(Layer layer) {
  for (
    var ancestor = layer.parent;
    ancestor != null;
    ancestor = ancestor.parent
  ) {
    if (_isolates(ancestor)) return ancestor;
  }
  return null;
}

void main() {
  const lens = PrismLensStyle(blur: 2);
  final presence = AnimationController(vsync: const TestVSync(), value: .8);
  tearDownAll(presence.dispose);

  final controls = <String, Widget>{
    'switch': const PrismSwitch(
      value: true,
      onChanged: null,
      style: PrismSwitchStyle(lens: lens),
    ),
    'slider': const PrismSlider(
      value: .4,
      onChanged: null,
      style: PrismSliderStyle(lens: lens),
    ),
    for (final variant in PrismSegmentedVariant.values)
      '${variant.name} segmented control': PrismSegmentedControl<int>(
        selectedValue: 1,
        onValueChanged: null,
        style: PrismSegmentedStyle(variant: variant, lens: lens),
        children: const {0: Text('One'), 1: Text('Two'), 2: Text('Three')},
      ),
  };

  for (final MapEntry(key: name, value: control) in controls.entries) {
    testWidgets(
      'a disabled $name puts no isolating layer above backdrop sampling',
      (tester) async {
        await tester.pumpWidget(
          glassHarness(imageKey: GlobalKey(), child: control),
        );
        await tester.pumpAndSettle();
        final sampling = tester.layers.where(
          (layer) =>
              layer is PrismSurfaceLayer ||
              layer is PrismFrostLayer ||
              layer is BackdropFilterLayer,
        );
        for (final layer in sampling) {
          expect(
            _isolatingAncestor(layer),
            isNull,
            reason: '$layer samples an isolated backdrop.',
          );
        }
      },
    );
  }

  for (final faded in [false, true]) {
    testWidgets(
      'a disabled glass segmented control keeps its glass outside the dimmed '
      'group${faded ? ' while fading' : ''}',
      (tester) async {
        const control = PrismSegmentedControl<int>(
          selectedValue: 1,
          onValueChanged: null,
          style: PrismSegmentedStyle(variant: PrismSegmentedVariant.glass),
          children: {0: Text('One'), 1: Text('Two'), 2: Text('Three')},
        );
        await tester.pumpWidget(
          glassHarness(
            imageKey: GlobalKey(),
            child: faded
                ? PrismPresence(progress: presence, child: control)
                : control,
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is RawPrismSurface && widget.role == PrismRole.toolbar,
          ),
          findsOneWidget,
        );
        for (final glass in [RawPrismSurface, PrismSelection]) {
          expect(
            find.descendant(
              of: find.byType(ColorFiltered),
              matching: find.byType(glass),
            ),
            findsNothing,
          );
        }
        expect(
          find.descendant(
            of: find.byType(ColorFiltered),
            matching: find.text('Two'),
          ),
          findsOneWidget,
        );
      },
    );
  }

  testWidgets('disabling the glass segmented control leaves its glass inputs', (
    tester,
  ) async {
    Future<List<Object?>> inputs({required bool enabled}) async {
      await tester.pumpWidget(
        glassHarness(
          imageKey: GlobalKey(),
          child: PrismSegmentedControl<int>(
            selectedValue: 1,
            onValueChanged: enabled ? (_) {} : null,
            style: const PrismSegmentedStyle(
              variant: PrismSegmentedVariant.glass,
            ),
            children: const {0: Text('One'), 1: Text('Two'), 2: Text('Three')},
          ),
        ),
      );
      await tester.pumpAndSettle();
      return [
        for (final surface in tester.widgetList<RawPrismSurface>(
          find.byType(RawPrismSurface),
        ))
          (
            surface.role,
            surface.glass,
            surface.shape,
            surface.optics,
            surface.blur,
            surface.resting,
            surface.lensRim,
            surface.disabledProminent,
          ),
        tester.widget<PrismSelection>(find.byType(PrismSelection)).selected,
      ];
    }

    expect(await inputs(enabled: false), await inputs(enabled: true));
  });

  testWidgets('a disabled control paints its resting thumb fill', (
    tester,
  ) async {
    await tester.pumpWidget(
      glassHarness(
        imageKey: GlobalKey(),
        child: PrismPresence(
          progress: presence,
          child: const PrismSwitch(
            value: true,
            onChanged: null,
            style: PrismSwitchStyle(lens: lens),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PrismSurfaceRenderWidget), findsNothing);
    final fill = tester.widget<ColoredBox>(
      find.descendant(
        of: find.byType(ControlLens),
        matching: find.byType(ColoredBox),
      ),
    );
    expect(fill.color.a, closeTo(.8, .001));
  });
}
