import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';

const _issue =
    'Issue 111: matched geometry and tooltips read ancestor transforms during '
    'build, so these fail on main until those reads move to layout or paint.';

late ui.FragmentProgram _program;

Widget _glass(String label) => PrismSurface(
  child: SizedBox(width: 60, height: 48, child: Center(child: Text(label))),
);

Widget _matched(bool visible, {Key? box}) => SizedBox(
  key: box,
  width: 60,
  height: 48,
  child: PrismVisibility(
    visible: visible,
    transition: PrismTransition.matchedGeometry,
    child: _glass('Extra'),
  ),
);

class _Source extends StatelessWidget {
  const new({this.box});

  final Key? box;

  @override
  Widget build(BuildContext context) {
    final recipe = PrismRecipe.resolve(
      PrismGlass.regular,
      ui.Brightness.light,
      PrismRole.surface,
      customOptics: false,
    );
    return Opacity(
      opacity: 0,
      child: PrismSurfaceRenderWidget(
        shader: _program.fragmentShader(),
        style: recipe.optics(24),
        shape: PrismShape.capsule,
        recipe: recipe,
        frost: const [],
        bleed: 0,
        sizedLens: false,
        press: 0,
        stretch: PrismStretchTransform.identity,
        group: PrismGroupScope.of(context),
        pixelRatio: 1,
        child: SizedBox(key: box, width: 60, height: 48),
      ),
    );
  }
}

Widget _row(
  Widget extra, {
  bool source = false,
  double gap = 0,
  Key? sourceBox,
}) => CupertinoApp(
  home: Center(
    child: PrismGroup(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (source) _Source(box: sourceBox) else _glass('Base'),
          SizedBox(width: 10 + gap),
          extra,
        ],
      ),
    ),
  ),
);

Iterable<Transform> _transforms(WidgetTester tester) => tester.widgetList(
  find.ancestor(of: find.text('Extra'), matching: find.byType(Transform)),
);

double _translate(WidgetTester tester) =>
    _transforms(tester)
        .map((transform) => transform.transform.storage[12])
        .firstWhere((dx) => dx != 0, orElse: () => 0);

double _scale(WidgetTester tester) =>
    _transforms(tester)
        .map((transform) => transform.transform.storage[0])
        .firstWhere((scale) => scale != 1, orElse: () => 1);

Route<void> _sheet() => CupertinoSheetRoute<void>(
  scrollableBuilder: (context, controller) => const SizedBox.expand(),
);

class _Page extends StatefulWidget {
  const new({required this.source});

  final bool source;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  bool extra = false;

  void toggle() => setState(() => extra = !extra);

  @override
  Widget build(BuildContext context) => Center(
    child: PrismGroup(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.source) const _Source() else _glass('Base'),
          const SizedBox(width: 10),
          _matched(extra),
        ],
      ),
    ),
  );
}

typedef _Wrap = Widget Function(Widget child);

void _reparentCases(String name, _Wrap wrap) {
  testWidgets('locate survives a reparent under a new $name', (tester) async {
    final keep = GlobalKey();
    await tester.pumpWidget(
      _row(KeyedSubtree(key: keep, child: _matched(false))),
    );
    await tester.pumpWidget(
      _row(wrap(KeyedSubtree(key: keep, child: _matched(true)))),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('stretchFor survives a reparent under a new $name', (
    tester,
  ) async {
    final keep = GlobalKey();
    await tester.pumpWidget(
      _row(KeyedSubtree(key: keep, child: _matched(false)), source: true),
    );
    await tester.pumpWidget(
      _row(KeyedSubtree(key: keep, child: _matched(true)), source: true),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(_translate(tester), lessThan(0));
    await tester.pumpWidget(
      _row(wrap(KeyedSubtree(key: keep, child: _matched(true))), source: true),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('a shown tooltip survives a reparent under a new $name', (
    tester,
  ) async {
    final tip = GlobalKey<PrismTooltipState>();
    Widget app(bool wrapped) {
      final tooltip = PrismTooltip(
        key: tip,
        message: 'Tip',
        child: const SizedBox(width: 60, height: 48),
      );
      return CupertinoApp(
        home: Center(child: wrapped ? wrap(tooltip) : tooltip),
      );
    }

    await tester.pumpWidget(app(false));
    tip.currentState!.show(temporary: false);
    await tester.pumpAndSettle();
    expect(find.text('Tip'), findsOneWidget);
    await tester.pumpWidget(app(true));
    expect(tester.takeException(), isNull);
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    _program = await ui.FragmentProgram.fromAsset('shaders/glass.frag');
  });

  group('ancestors whose paint transform needs no layout', () {
    _reparentCases(
      'Padding',
      (child) => Padding(padding: EdgeInsets.zero, child: child),
    );
    _reparentCases(
      'RotatedBox',
      (child) => RotatedBox(quarterTurns: 0, child: child),
    );

    testWidgets('matched glass in flight survives a page push', (tester) async {
      await tester.pumpWidget(const CupertinoApp(home: _Page(source: true)));
      tester.state<_PageState>(find.byType(_Page)).toggle();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(_translate(tester), lessThan(0));
      Navigator.of(tester.element(find.byType(_Page))).push(
        CupertinoPageRoute<void>(builder: (context) => const SizedBox.expand()),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  });

  group('build-time geometry reads', skip: _issue, () {
    _reparentCases(
      'Transform.scale',
      (child) => Transform.scale(scale: 1, child: child),
    );
    _reparentCases(
      'FractionalTranslation',
      (child) => FractionalTranslation(translation: Offset.zero, child: child),
    );
    _reparentCases('FittedBox', (child) => FittedBox(child: child));
    _reparentCases(
      'ListView item',
      (child) =>
          SizedBox(width: 60, height: 48, child: ListView(children: [child])),
    );

    testWidgets('hiding matched glass in the frame a sheet is pushed', (
      tester,
    ) async {
      await tester.pumpWidget(const CupertinoApp(home: _Page(source: false)));
      final page = tester.state<_PageState>(find.byType(_Page))..toggle();
      await tester.pumpAndSettle();
      page.toggle();
      Navigator.of(page.context).push(_sheet());
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('matched glass in flight while a sheet is pushed', (
      tester,
    ) async {
      await tester.pumpWidget(const CupertinoApp(home: _Page(source: true)));
      final page = tester.state<_PageState>(find.byType(_Page))..toggle();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(_translate(tester), lessThan(0));
      Navigator.of(page.context).push(_sheet());
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('a shown tooltip while a sheet is pushed', (tester) async {
      final tip = GlobalKey<PrismTooltipState>();
      await tester.pumpWidget(
        CupertinoApp(
          home: Center(
            child: PrismTooltip(
              key: tip,
              message: 'Tip',
              child: const SizedBox(width: 60, height: 48),
            ),
          ),
        ),
      );
      tip.currentState!.show(temporary: false);
      await tester.pumpAndSettle();
      Navigator.of(tip.currentContext!).push(_sheet());
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('matched origin follows a neighbour that moves each frame', (
      tester,
    ) async {
      final keep = GlobalKey();
      final extraBox = GlobalKey();
      final sourceBox = GlobalKey();
      Widget app(bool visible, double gap) => _row(
        KeyedSubtree(
          key: keep,
          child: _matched(visible, box: extraBox),
        ),
        source: true,
        gap: gap,
        sourceBox: sourceBox,
      );
      await tester.pumpWidget(app(false, 0));
      await tester.pumpWidget(app(true, 8));
      for (var frame = 2; frame < 10; frame++) {
        await tester.pumpWidget(
          app(true, 8.0 * frame),
          duration: const Duration(milliseconds: 16),
        );
        final source = tester.getCenter(find.byKey(sourceBox));
        final extra = tester.getCenter(find.byKey(extraBox));
        final progress = (_scale(tester) - .2) / .8;
        expect(
          _translate(tester),
          closeTo((source.dx - extra.dx) * (1 - progress), .5),
        );
      }
    });

    testWidgets('a shown tooltip follows a target its parent moves', (
      tester,
    ) async {
      final tip = GlobalKey<PrismTooltipState>();
      final box = GlobalKey();
      Widget app(double left) => CupertinoApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: Padding(
            padding: EdgeInsets.only(left: left, top: 200),
            child: PrismTooltip(
              key: tip,
              message: 'Tip',
              child: SizedBox(key: box, width: 60, height: 48),
            ),
          ),
        ),
      );
      await tester.pumpWidget(app(40));
      tip.currentState!.show(temporary: false);
      await tester.pumpAndSettle();
      await tester.pumpWidget(app(240));
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(find.text('Tip')).dx,
        closeTo(tester.getCenter(find.byKey(box)).dx, 1),
      );
    });
  });
}
