import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

Widget _app(Widget child, {PrismThemeData? theme}) => CupertinoApp(
  home: PrismTheme(
    data: theme ?? const PrismThemeData(),
    child: Center(child: SizedBox(width: 360, child: child)),
  ),
);

final Finder _glass = find.byWidgetPredicate(
  (widget) => widget is RawPrismSurface && widget.role == PrismRole.searchField,
);

void main() {
  test('input styles have value equality and merge field by field', () {
    expect(
      const PrismTextFieldStyle(height: 52, plain: false),
      const PrismTextFieldStyle(height: 52, plain: false),
    );
    expect(
      const PrismTextFieldStyle(height: 52)
          .merge(const PrismTextFieldStyle(plain: false)),
      const PrismTextFieldStyle(height: 52, plain: false),
    );
    expect(
      const PrismFormStyle(rowMinHeight: 44).copyWith(cornerRadius: 12),
      const PrismFormStyle(rowMinHeight: 44, cornerRadius: 12),
    );
    expect(
      const PrismFormStyle(showSeparators: false)
          .merge(const PrismFormStyle(separatorInset: 0)),
      const PrismFormStyle(showSeparators: false, separatorInset: 0),
    );
    expect(
      const PrismTooltipStyle(preferBelow: true, maxWidth: 200).hashCode,
      const PrismTooltipStyle(preferBelow: true, maxWidth: 200).hashCode,
    );
    expect(
      const PrismThemeData(textField: PrismTextFieldStyle(height: 60))
          .merge(const PrismThemeData(tooltip: PrismTooltipStyle(offset: 4))),
      const PrismThemeData(
        textField: PrismTextFieldStyle(height: 60),
        tooltip: PrismTooltipStyle(offset: 4),
      ),
    );
  });

  testWidgets('a text field is a 48 point glass capsule that reports edits', (
    tester,
  ) async {
    final changes = <String>[];
    String? submitted;
    await tester.pumpWidget(
      _app(
        PrismTextField(
          placeholder: 'Name',
          maxLength: 5,
          onChanged: changes.add,
          onSubmitted: (value) => submitted = value,
        ),
      ),
    );
    expect(_glass, findsOneWidget);
    expect(tester.getSize(find.byType(PrismTextField)), const Size(360, 48));
    expect(find.text('Name'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'Maya Chen');
    expect(changes.last, 'Maya ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    expect(submitted, 'Maya ');
    expect(
      tester
          .getSemantics(find.byType(EditableText))
          .flagsCollection
          .isTextField,
      isTrue,
    );
  });

  testWidgets('single-line content stays centred in the full-height field', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PrismTextField(key: ValueKey('bare'), label: 'Bare'),
            PrismTextField(
              key: ValueKey('decorated'),
              placeholder: 'Name',
              prefix: Text('P'),
              suffix: Text('S'),
            ),
          ],
        ),
      ),
    );
    for (final key in ['bare', 'decorated']) {
      final field = find.byKey(ValueKey(key));
      final editor = find.descendant(
        of: field,
        matching: find.byType(EditableText),
      );
      expect(tester.getCenter(editor).dy, tester.getCenter(field).dy);
    }
    for (final text in ['Name', 'P', 'S']) {
      expect(
        tester.getCenter(find.text(text)).dy,
        tester.getCenter(find.byKey(const ValueKey('decorated'))).dy,
      );
    }
  });

  testWidgets('obscured, multiline, themed and clearable fields', (
    tester,
  ) async {
    final controller = TextEditingController(text: 'secret');
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      _app(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PrismTextField(
              key: const ValueKey('secret'),
              controller: controller,
              obscureText: true,
              style: const PrismTextFieldStyle(showClearButton: true),
            ),
            const PrismTextField(
              key: ValueKey('notes'),
              maxLines: null,
              minLines: 3,
            ),
          ],
        ),
        theme: const PrismThemeData(textField: PrismTextFieldStyle(height: 56)),
      ),
    );
    final secret = find.byKey(const ValueKey('secret'));
    expect(tester.getSize(secret).height, 56);
    expect(
      tester
          .widget<EditableText>(
            find.descendant(of: secret, matching: find.byType(EditableText)),
          )
          .obscureText,
      isTrue,
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('notes'))).height,
      greaterThan(70),
    );
    expect(find.bySemanticsLabel('Clear'), findsNothing);
    await tester.tap(secret);
    await tester.pump();
    expect(find.bySemanticsLabel('Clear'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Clear'));
    await tester.pump();
    expect(controller.text, isEmpty);
  });

  testWidgets('a form section lays rows out with the native metrics', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        PrismFormSection(
          header: const Text('Account'),
          footer: const Text('Footer'),
          children: [
            const PrismTextField(key: ValueKey('name'), placeholder: 'Name'),
            const PrismFormRow(
              key: ValueKey('email'),
              label: Text('Email'),
              child: PrismTextField(placeholder: 'you@example.com'),
            ),
            PrismFormRow(
              key: const ValueKey('tap'),
              label: const Text('About'),
              onTap: () => taps++,
            ),
          ],
        ),
      ),
    );
    expect(_glass, findsNothing);
    final bare = tester.getRect(find.byKey(const ValueKey('name')));
    expect(bare.height, closeTo(52, .01));
    expect(
      tester.getRect(find.text('Name')).left - bare.left,
      closeTo(20, .01),
    );
    final email = tester.getRect(find.byKey(const ValueKey('email')));
    final section = tester.getRect(find.byType(PrismFormSection));
    expect(email.height, closeTo(52, .01));
    expect(email.left - section.left, closeTo(20, .01));
    expect(section.right - email.right, closeTo(20, .01));
    final label = tester.getRect(find.text('Email'));
    expect(label.left - email.left, closeTo(20, .01));
    expect(
      tester.getTopLeft(find.text('Account')).dx - section.left,
      closeTo(40, .01),
    );
    expect(
      tester.getTopLeft(find.text('Footer')).dy,
      greaterThan(tester.getRect(find.byKey(const ValueKey('tap'))).bottom),
    );
    await tester.tap(find.byKey(const ValueKey('tap')));
    expect(taps, 1);

    await tester.pumpWidget(
      _app(
        const PrismFormSection(
          style: PrismFormStyle(
            rowMinHeight: 64,
            margin: EdgeInsets.zero,
            showSeparators: false,
          ),
          children: [
            PrismFormRow(key: ValueKey('row'), label: Text('Tall')),
            PrismTextField(
              key: ValueKey('glass'),
              style: PrismTextFieldStyle(plain: false),
            ),
          ],
        ),
      ),
    );
    final row = tester.getRect(find.byKey(const ValueKey('row')));
    expect(row.height, closeTo(64, .01));
    expect(row.width, 360);
    expect(_glass, findsOneWidget);
  });

  testWidgets('a long row label wraps instead of overflowing', (tester) async {
    await tester.pumpWidget(
      const CupertinoApp(
        home: Center(
          child: SizedBox(
            width: 200,
            child: PrismFormSection(
              children: [
                PrismFormRow(
                  label: Text('A label that is far too long for this row'),
                  child: Text('Value'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final row = tester.getRect(find.byType(PrismFormRow));
    expect(
      tester.getRect(find.text('Value')).right,
      lessThanOrEqualTo(row.right),
    );
    expect(row.height, greaterThan(52));
  });

  testWidgets('row parts are 12 points apart with or without a child', (
    tester,
  ) async {
    const fill = SizedBox(width: double.infinity, height: 20);
    const part = SizedBox(width: 30, height: 20);
    await tester.pumpWidget(
      _app(
        const PrismFormSection(
          children: [
            PrismFormRow(
              leading: SizedBox(key: ValueKey('icon'), width: 30, height: 20),
              label: SizedBox(key: ValueKey('label'), child: fill),
              trailing: SizedBox(key: ValueKey('switch'), child: part),
            ),
            PrismFormRow(
              label: SizedBox(key: ValueKey('name'), child: part),
              trailing: SizedBox(key: ValueKey('chevron'), child: part),
              child: SizedBox(key: ValueKey('value'), child: fill),
            ),
          ],
        ),
      ),
    );
    Rect rect(String key) => tester.getRect(find.byKey(ValueKey(key)));
    expect(rect('label').left - rect('icon').right, 12);
    expect(rect('switch').left - rect('label').right, 12);
    expect(rect('value').left - rect('name').right, 12);
    expect(rect('chevron').left - rect('value').right, 12);
  });

  testWidgets('a text form field validates, saves and resets', (tester) async {
    final form = GlobalKey<FormState>();
    String? saved;
    Widget page({required bool grouped}) {
      final field = PrismTextFormField(
        initialValue: 'a',
        placeholder: 'Email',
        rowLabel: grouped ? const Text('Email') : null,
        validator: (value) =>
            value != null && value.contains('@') ? null : 'Enter an email',
        onSaved: (value) => saved = value,
      );
      return _app(
        Form(
          key: form,
          child: grouped ? PrismFormSection(children: [field]) : field,
        ),
      );
    }

    for (final grouped in [false, true]) {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(page(grouped: grouped));
      expect(find.text('Enter an email'), findsNothing);
      expect(form.currentState!.validate(), isFalse);
      await tester.pump();
      expect(find.text('Enter an email'), findsOneWidget, reason: '$grouped');
      await tester.enterText(find.byType(EditableText), 'maya@example.com');
      await tester.pump();
      expect(form.currentState!.validate(), isTrue);
      await tester.pump();
      expect(find.text('Enter an email'), findsNothing);
      form.currentState!.save();
      expect(saved, 'maya@example.com');
      form.currentState!.reset();
      await tester.pump();
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        'a',
      );
    }
  });

  testWidgets('a hold shows the tooltip; release and a drag dismiss it', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        PrismTooltip(
          message: 'Refresh now',
          style: const PrismTooltipStyle(
            waitDuration: Duration(milliseconds: 300),
            showDuration: Duration(milliseconds: 800),
          ),
          child: PrismButton(
            label: 'Refresh',
            onPressed: () => taps++,
            child: const Text('Go'),
          ),
        ),
      ),
    );
    expect(find.text('Refresh now'), findsNothing);
    expect(
      tester.getSemantics(find.byType(PrismTooltip)).tooltip,
      'Refresh now',
    );
    final target = tester.getRect(find.byType(PrismButton));
    final finger = await tester.startGesture(target.center);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Refresh now'), findsNothing);
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpAndSettle();
    expect(find.text('Refresh now'), findsOneWidget);
    final bubble = tester.getRect(find.text('Refresh now'));
    expect(bubble.bottom, lessThan(target.top));
    expect((bubble.center.dx - target.center.dx).abs(), lessThan(1));
    await finger.up();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Refresh now'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Refresh now'), findsNothing);

    final drag = await tester.startGesture(target.center);
    await tester.pump(const Duration(milliseconds: 100));
    await drag.moveBy(const Offset(0, 40));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Refresh now'), findsNothing);
    await drag.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a disabled tooltip is not announced', (tester) async {
    Future<String> announced({required bool enabled}) async {
      await tester.pumpWidget(
        _app(
          PrismTooltip(
            message: 'Refresh now',
            enabled: enabled,
            child: PrismButton(
              label: 'Refresh',
              onPressed: () {},
              child: const Text('Go'),
            ),
          ),
        ),
      );
      return tester.getSemantics(find.byType(PrismTooltip)).tooltip;
    }

    expect(await announced(enabled: false), isEmpty);
    expect(await announced(enabled: true), 'Refresh now');
  });

  testWidgets('tooltips follow hover, placement and programmatic control', (
    tester,
  ) async {
    final key = GlobalKey<PrismTooltipState>();
    await tester.pumpWidget(
      CupertinoApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: PrismTooltip(
            key: key,
            message: 'Near the corner',
            style: const PrismTooltipStyle(
              waitDuration: Duration(milliseconds: 100),
            ),
            child: const SizedBox(width: 40, height: 40),
          ),
        ),
      ),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(400, 400));
    await mouse.moveTo(const Offset(20, 20));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpAndSettle();
    final bubble = tester.getRect(find.text('Near the corner'));
    expect(bubble.top, greaterThan(40));
    expect(bubble.left, greaterThanOrEqualTo(12));
    await mouse.moveTo(const Offset(400, 400));
    await tester.pumpAndSettle();
    expect(find.text('Near the corner'), findsNothing);

    key.currentState!.show(temporary: false);
    await tester.pumpAndSettle();
    expect(find.text('Near the corner'), findsOneWidget);
    key.currentState!.hide();
    await tester.pumpAndSettle();
    expect(find.text('Near the corner'), findsNothing);
  });

  testWidgets('the bubble clears the device safe area when padding is zeroed', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(top: 177, bottom: 102);
    addTearDown(tester.view.reset);
    final key = GlobalKey<PrismTooltipState>();
    await tester.pumpWidget(
      CupertinoApp(
        home: Builder(
          builder: (context) => MediaQuery.removePadding(
            context: context,
            removeTop: true,
            removeBottom: true,
            child: Overlay.wrap(
              child: SafeArea(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 60),
                    child: PrismTooltip(
                      key: key,
                      message: 'Below the island',
                      child: const SizedBox(width: 40, height: 40),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    key.currentState!.show(temporary: false);
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Below the island')).top, greaterThan(100));
  });

  testWidgets('useRootOverlay lifts the bubble out of a nested overlay', (
    tester,
  ) async {
    for (final root in [false, true]) {
      final key = GlobalKey<PrismTooltipState>();
      await tester.pumpWidget(
        CupertinoApp(
          home: Stack(
            children: [
              Positioned(
                left: 100,
                top: 200,
                width: 300,
                height: 300,
                child: Overlay.wrap(
                  key: ValueKey(root),
                  child: Center(
                    child: PrismTooltip(
                      key: key,
                      message: 'Lifted',
                      useRootOverlay: root,
                      child: const SizedBox(width: 40, height: 40),
                    ),
                  ),
                ),
              ),
              const Positioned.fill(
                child: ColoredBox(color: Color(0x80000000)),
              ),
            ],
          ),
        ),
      );
      key.currentState!.show(temporary: false);
      await tester.pumpAndSettle();
      final nested = tester.renderObject(find.byType(Overlay).last);
      var inNested = false;
      for (
        RenderObject? node = tester.renderObject(find.text('Lifted'));
        node != null;
        node = node.parent
      ) {
        inNested |= node == nested;
      }
      expect(inNested, !root);
      final bubble = tester.getRect(find.text('Lifted'));
      final target = tester.getRect(find.byType(SizedBox).last);
      expect((bubble.center.dx - target.center.dx).abs(), lessThan(1));
      expect(bubble.bottom, lessThan(target.top));
    }
  });

  testWidgets('the bubble leaves the glass group of its trigger', (
    tester,
  ) async {
    final key = GlobalKey<PrismTooltipState>();
    PrismGroupData? trigger;
    PrismGroupData? bubble;
    await tester.pumpWidget(
      _app(
        PrismGroup(
          child: PrismTooltip.rich(
            key: key,
            richMessage: Builder(
              builder: (context) {
                bubble = PrismGroupScope.of(context);
                return const Text('Grouped');
              },
            ),
            child: Builder(
              builder: (context) {
                trigger = PrismGroupScope.of(context);
                return const SizedBox(width: 40, height: 40);
              },
            ),
          ),
        ),
      ),
    );
    key.currentState!.show(temporary: false);
    await tester.pumpAndSettle();
    expect(find.text('Grouped'), findsOneWidget);
    expect(trigger, isNotNull);
    expect(bubble, isNull);
  });
}
