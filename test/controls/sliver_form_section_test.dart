import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

const _white = Color(0xFFFFFFFF);

Widget _app(
  List<Widget> slivers, {
  TextDirection direction = TextDirection.ltr,
  ScrollController? controller,
}) => CupertinoApp(
  home: PrismTheme(
    child: Directionality(
      textDirection: direction,
      child: Center(
        child: SizedBox(
          width: 360,
          child: CustomScrollView(controller: controller, slivers: slivers),
        ),
      ),
    ),
  ),
);

Widget _row(int index) =>
    PrismFormRow(key: ValueKey('row-$index'), label: Text('Row $index'));

Widget _section(
  int count, {
  PrismFormStyle? style,
  bool ends = true,
  String tag = '',
}) => SliverToBoxAdapter(
  child: PrismFormSection(
    style: style,
    header: ends ? Text('Header$tag') : null,
    footer: ends ? Text('Footer$tag') : null,
    children: [for (var index = 0; index < count; index++) _row(index)],
  ),
);

Widget _sliver(
  int count, {
  PrismFormStyle? style,
  bool ends = true,
  String tag = '',
  IndexedWidgetBuilder? builder,
}) => PrismSliverFormSection(
  style: style,
  header: ends ? Text('Header$tag') : null,
  footer: ends ? Text('Footer$tag') : null,
  itemCount: count,
  itemBuilder: builder ?? (context, index) => _row(index),
);

List<Invocation> _paint(WidgetTester tester) {
  final canvas = TestRecordingCanvas();
  tester
      .renderObject(find.byType(Viewport))
      .paint(TestRecordingPaintingContext(canvas), Offset.zero);
  return [for (final call in canvas.invocations) call.invocation];
}

List<RSuperellipse> _backgrounds(List<Invocation> calls, Color color) {
  bool fills(Invocation call, Symbol member) =>
      call.memberName == member &&
      (call.positionalArguments[1] as Paint).color == color;
  return [
    for (var index = 0; index < calls.length; index++)
      if (fills(calls[index], #drawRSuperellipse) ||
          calls[index].memberName == #clipRSuperellipse &&
              fills(calls[index + 1], #drawRect))
        calls[index].positionalArguments[0] as RSuperellipse,
  ];
}

List<RSuperellipse> _clips(List<Invocation> calls) => [
  for (final call in calls)
    if (call.memberName == #clipRSuperellipse)
      call.positionalArguments[0] as RSuperellipse,
];

List<Rect> _separators(WidgetTester tester) => [
  for (final element in find.byType(ColoredBox).evaluate())
    if (element.renderObject case final RenderBox box
        when box.size.height > 0 && box.size.height < 1)
      box.localToGlobal(Offset.zero) & box.size,
];

Rect? _rect(WidgetTester tester, Finder finder) {
  if (finder.evaluate().isEmpty) return null;
  final rect = tester.getRect(finder);
  return rect.overlaps(tester.getRect(find.byType(Viewport))) ? rect : null;
}

Rect _rowRect(WidgetTester tester, int index) =>
    tester.getRect(find.byKey(ValueKey('row-$index')));

List<Object?> _geometry(
  WidgetTester tester,
  int count, {
  Color background = _white,
  List<String> tags = const [''],
}) => [
  for (final tag in tags) ...[
    _rect(tester, find.text('Header$tag')),
    _rect(tester, find.text('Footer$tag')),
  ],
  for (var index = 0; index < count; index++)
    _rect(tester, find.byKey(ValueKey('row-$index'))),
  for (final separator in _separators(tester))
    if (separator.overlaps(tester.getRect(find.byType(Viewport)))) separator,
  for (final shape in _backgrounds(_paint(tester), background)) ...[
    shape.outerRect.intersect(
      Offset.zero & tester.getSize(find.byType(Viewport)),
    ),
    shape.tlRadius,
    shape.trRadius,
    shape.blRadius,
    shape.brRadius,
  ],
];

void _expectSame(List<Object?> actual, List<Object?> expected, String reason) {
  expect(actual.length, expected.length, reason: reason);
  for (var index = 0; index < actual.length; index++) {
    final value = expected[index];
    expect(
      actual[index],
      value is Rect ? rectMoreOrLessEquals(value, epsilon: 1e-9) : value,
      reason: '$reason, entry $index',
    );
  }
}

double _edge(RSuperellipse shape, double y) {
  final path = Path()..addRSuperellipse(shape);
  var inside = shape.left + shape.tlRadiusX;
  var outside = shape.left;
  for (var step = 0; step < 30; step++) {
    final middle = (inside + outside) / 2;
    if (path.contains(Offset(middle, y))) {
      inside = middle;
    } else {
      outside = middle;
    }
  }
  return inside;
}

void main() {
  testWidgets('a form section keeps its geometry', (tester) async {
    await tester.pumpWidget(_app([_section(3)]));
    const third = 1 / 3;
    _expectSame(_geometry(tester, 3), [
      const Rect.fromLTRB(260, 10, 540, 27),
      const Rect.fromLTRB(260, 193 + 2 * third + 8, 540, 193 + 2 * third + 25),
      const Rect.fromLTRB(240, 37, 560, 89),
      const Rect.fromLTRB(240, 89 + third, 560, 141 + third),
      const Rect.fromLTRB(240, 141 + 2 * third, 560, 193 + 2 * third),
      const Rect.fromLTRB(260, 89, 540, 89 + third),
      const Rect.fromLTRB(260, 141 + third, 540, 141 + 2 * third),
      const Rect.fromLTRB(20, 37, 340, 193 + 2 * third),
      const Radius.circular(26),
      const Radius.circular(26),
      const Radius.circular(26),
      const Radius.circular(26),
    ], 'default section');
  });

  testWidgets('a sliver section builds only the rows near the viewport', (
    tester,
  ) async {
    final built = <int>{};
    var calls = 0;
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(controller: controller, [
        _sliver(
          10000,
          builder: (context, index) {
            calls++;
            built.add(index);
            return _row(index);
          },
        ),
      ]),
    );
    expect(calls, lessThan(20));
    expect(built, contains(0));
    expect(built, isNot(contains(30)));

    for (var page = 1; page <= 10; page++) {
      controller.jumpTo(page * 500.0);
      await tester.pump();
      expect(find.byType(PrismFormRow).evaluate().length, lessThan(20));
    }
    expect(
      built,
      containsAll([for (var index = 0; index < 100; index++) index]),
    );
    expect(calls, lessThan(130));
  });

  testWidgets('a sliver section matches the boxed section', (tester) async {
    const styles = <PrismFormStyle?>[
      null,
      PrismFormStyle(
        margin: EdgeInsetsDirectional.fromSTEB(8, 4, 30, 12),
        cornerRadius: 12,
        separatorInset: 44,
        backgroundColor: Color(0xFF123456),
        separatorColor: Color(0xFF654321),
        sectionSpacing: 50,
      ),
      PrismFormStyle(showSeparators: false, rowMinHeight: 64),
    ];
    for (final direction in TextDirection.values) {
      for (final style in styles) {
        for (final ends in [true, false]) {
          final reason = '$direction $style ends: $ends';
          final background = style?.backgroundColor ?? _white;
          await tester.pumpWidget(
            _app(direction: direction, [_section(4, style: style, ends: ends)]),
          );
          final expected = _geometry(tester, 4, background: background);
          await tester.pumpWidget(
            _app(direction: direction, [_sliver(4, style: style, ends: ends)]),
          );
          _expectSame(
            _geometry(tester, 4, background: background),
            expected,
            reason,
          );
          expect(
            _separators(tester).length,
            style?.showSeparators == false ? 0 : 3,
            reason: reason,
          );
        }
      }
    }
  });

  testWidgets('two stacked sliver sections match two boxed sections', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app([_section(2, tag: 'A'), _section(3, tag: 'B')]),
    );
    final expected = _geometry(tester, 0, tags: ['A', 'B']);
    await tester.pumpWidget(_app([_sliver(2, tag: 'A'), _sliver(3, tag: 'B')]));
    _expectSame(
      _geometry(tester, 0, tags: ['A', 'B']),
      expected,
      'stacked sections',
    );
  });

  testWidgets('a single row and an empty section match the boxed section', (
    tester,
  ) async {
    for (final count in [0, 1]) {
      await tester.pumpWidget(_app([_section(count)]));
      final expected = _geometry(tester, count);
      await tester.pumpWidget(_app([_sliver(count)]));
      _expectSame(_geometry(tester, count), expected, '$count rows');
    }
    expect(
      _backgrounds(_paint(tester), _white).single,
      _clips(_paint(tester)).single,
    );

    await tester.pumpWidget(_app([_sliver(0)]));
    expect(_backgrounds(_paint(tester), _white), isEmpty);
    expect(_clips(_paint(tester)), isEmpty);
  });

  testWidgets('only the first and last rows clip, with the section corners', (
    tester,
  ) async {
    for (final direction in TextDirection.values) {
      await tester.pumpWidget(_app(direction: direction, [_section(5)]));
      final section = _backgrounds(_paint(tester), _white).single;
      await tester.pumpWidget(_app(direction: direction, [_sliver(5)]));
      final calls = _paint(tester);
      expect(_backgrounds(calls, _white).single, section);
      final clips = _clips(calls);
      expect(clips, hasLength(2));
      final viewport = tester.getTopLeft(find.byType(Viewport));
      final first = _rowRect(tester, 0).shift(-viewport);
      final last = _rowRect(tester, 4).shift(-viewport);
      const radius = Radius.circular(26);
      expect(
        clips.first,
        const BorderRadius.vertical(top: radius).toRSuperellipse(first),
      );
      expect(
        clips.last,
        const BorderRadius.vertical(bottom: radius).toRSuperellipse(last),
      );
      expect(clips.first.tlRadius, section.tlRadius);
      expect(clips.last.brRadius, section.brRadius);
      for (var y = 0.5; y < 26; y += 0.5) {
        expect(
          _edge(clips.first, first.top + y),
          moreOrLessEquals(_edge(section, section.top + y), epsilon: .25),
          reason: 'top corner at $y',
        );
      }
    }
  });

  testWidgets('the background scrolls with its rows and ends at the last', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(controller: controller, [_section(30)]));
    controller.jumpTo(300);
    await tester.pump();
    final expected = _geometry(tester, 30);
    await tester.pumpWidget(_app(controller: controller, [_sliver(30)]));
    controller.jumpTo(300);
    await tester.pump();
    _expectSame(_geometry(tester, 30), expected, 'half scrolled');

    await tester.pumpWidget(_app(controller: controller, [_sliver(2000)]));
    controller.jumpTo(1000 * 52.0);
    await tester.pump();
    final viewport = tester.getSize(find.byType(Viewport));
    var background = _backgrounds(_paint(tester), _white).single;
    expect(background.top, lessThan(-viewport.height));
    expect(background.bottom, greaterThan(viewport.height * 2));
    expect(_clips(_paint(tester)), isEmpty);

    controller.jumpTo(controller.position.maxScrollExtent);
    await tester.pumpAndSettle();
    final viewportTop = tester.getTopLeft(find.byType(Viewport)).dy;
    background = _backgrounds(_paint(tester), _white).single;
    expect(
      background.bottom,
      moreOrLessEquals(_rowRect(tester, 1999).bottom - viewportTop),
    );
    expect(_clips(_paint(tester)), hasLength(1));
  });

  testWidgets('rows keep their state when the row count changes', (
    tester,
  ) async {
    await tester.pumpWidget(_app([_sliver(3)]));
    final last = tester.element(find.byKey(const ValueKey('row-2')));
    await tester.pumpWidget(_app([_sliver(4)]));
    expect(tester.element(find.byKey(const ValueKey('row-2'))), same(last));
    await tester.pumpWidget(_app([_sliver(3)]));
    expect(tester.element(find.byKey(const ValueKey('row-2'))), same(last));
  });

  testWidgets('rows tap, show errors, hold switches and fold in fields', (
    tester,
  ) async {
    var taps = 0;
    var on = false;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => _app([
          PrismSliverFormSection(
            style: const PrismFormStyle(rowMinHeight: 60),
            itemCount: 4,
            itemBuilder: (context, index) => switch (index) {
              0 => PrismFormRow(
                key: const ValueKey('tap'),
                label: const Text('About'),
                onTap: () => taps++,
              ),
              1 => const PrismFormRow(label: Text('Name'), error: 'Add a name'),
              2 => PrismFormRow(
                label: const Text('Updates'),
                trailing: PrismSwitch(
                  label: 'Updates',
                  value: on,
                  onChanged: (value) => setState(() => on = value),
                ),
              ),
              _ => const PrismTextField(
                key: ValueKey('field'),
                placeholder: 'Plain',
              ),
            },
          ),
        ]),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('tap')));
    expect(taps, 1);
    expect(find.text('Add a name'), findsOneWidget);
    expect(tester.getSize(find.byKey(const ValueKey('tap'))).height, 60);
    await tester.tap(find.byType(PrismSwitch));
    await tester.pumpAndSettle();
    expect(on, isTrue);
    expect(tester.getSize(find.byKey(const ValueKey('field'))).height, 60);
  });

  testWidgets('a text form field validates inside a sliver section', (
    tester,
  ) async {
    final form = GlobalKey<FormState>();
    await tester.pumpWidget(
      CupertinoApp(
        home: Form(
          key: form,
          child: CustomScrollView(
            slivers: [
              PrismSliverFormSection(
                itemCount: 1,
                itemBuilder: (context, index) => PrismTextFormField(
                  rowLabel: const Text('Email'),
                  validator: (value) => value != null && value.contains('@')
                      ? null
                      : 'Enter an email',
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(form.currentState!.validate(), isFalse);
    await tester.pump();
    expect(find.text('Enter an email'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'maya@example.com');
    expect(form.currentState!.validate(), isTrue);
    await tester.pump();
    expect(find.text('Enter an email'), findsNothing);
  });
}
