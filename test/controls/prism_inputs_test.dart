import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/controls/control_material.dart';
import 'package:liquid_prism/src/rendering/surface.dart';

Widget host(Widget child, {bool rtl = false, bool reduced = false}) =>
    Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: PrismTheme(
          brightness: Brightness.dark,
          child: Center(
            child: SizedBox(
              width: 300,
              child: Align(heightFactor: 1, child: child),
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets('quick switch tap completes lift before the native unlift', (
    tester,
  ) async {
    var value = false;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) => PrismSwitch(
            value: value,
            onChanged: (next) => setState(() => value = next),
          ),
        ),
      ),
    );
    final thumb = find.byType(ControlThumb);
    final finger = await tester.startGesture(tester.getCenter(thumb));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 67));
    await finger.up();
    await tester.pump();
    expect(value, isTrue);
    await tester.pump(const Duration(milliseconds: 133));
    expect(tester.getSize(thumb).width, inInclusiveRange(58, 61));
    await tester.pump(const Duration(milliseconds: 20));
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.getSize(thumb).width, greaterThan(48));
    await tester.pumpAndSettle();
    expect(tester.getSize(thumb), const Size(37, 24));

    final held = await tester.startGesture(tester.getCenter(thumb));
    await tester.pumpAndSettle();
    expect(tester.getSize(thumb).width, 58);
    await held.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.getSize(thumb).width, lessThan(55));
    await tester.pumpAndSettle();
    expect(value, isFalse);
  });
  for (final rtl in [false, true]) {
    testWidgets('held slider exposes a fully filled track at 100%, RTL=$rtl', (
      tester,
    ) async {
      var value = .5;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => PrismSlider(
              value: value,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
          rtl: rtl,
        ),
      );
      final start = tester.getCenter(find.byType(RawPrismSurface));
      final finger = await tester.startGesture(start);
      await tester.pumpAndSettle();
      await finger.moveTo(start + Offset(rtl ? -400 : 400, 0));
      await tester.pump();
      expect(value, 1);
      final track = tester.getRect(find.byType(ControlTrack).first);
      final fill = tester.getRect(find.byType(ControlTrack).last);
      expect(fill.left, closeTo(track.left, .01));
      expect(fill.right, closeTo(track.right, .01));
      await finger.moveTo(start + Offset(rtl ? 400 : -400, 0));
      await tester.pump();
      expect(value, 0);
      expect(tester.getSize(find.byType(ControlTrack).last).width, 0);
      await finger.up();
      await tester.pumpAndSettle();
    });
  }
  testWidgets(
    'brief fast slider flick produces flex while contact remains held',
    (tester) async {
      var value = .5;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => PrismSlider(
              value: value,
              onChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      );
      final lens = find.byType(RawPrismSurface);
      final start = tester.getCenter(lens);
      var clock = const Duration(seconds: 1);
      final finger = await tester.createGesture();
      await finger.down(start, timeStamp: clock);
      await tester.pumpAndSettle();
      final held = tester.getRect(lens).size;
      for (var i = 1; i <= 6; i++) {
        clock += const Duration(milliseconds: 8);
        await finger.moveTo(start + Offset(i * 12.0, 0), timeStamp: clock);
        await tester.pump(const Duration(milliseconds: 8));
      }
      var widest = tester.getRect(lens).width;
      var shortest = tester.getRect(lens).height;
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        final rect = tester.getRect(lens);
        if (rect.width > widest) widest = rect.width;
        if (rect.height < shortest) shortest = rect.height;
      }
      expect(widest, greaterThan(held.width * 1.08));
      expect(shortest, lessThan(held.height * .92));
      await finger.cancel();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('switch impacts follow toggles and drag '
      'boundaries without release duplicates', (tester) async {
    final impacts = <Object?>[];
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          impacts.add(call.arguments);
        }
        return null;
      });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    var value = false;
    var enabled = true;
    var haptics = true;
    late StateSetter update;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return PrismSwitch(
              value: value,
              label: 'Power',
              onChanged: enabled
                  ? (next) => setState(() => value = next)
                  : null,
              style: PrismSwitchStyle(haptics: haptics),
            );
          },
        ),
      ),
    );
    final control = find.byType(PrismSwitch);
    await tester.tap(control);
    await tester.pumpAndSettle();
    expect(value, isTrue);
    expect(impacts, ['HapticFeedbackType.lightImpact']);
    Focus.of(tester.element(find.byType(ControlThumb))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.end);
    await tester.pumpAndSettle();
    expect(impacts, hasLength(1), reason: 'An unchanged state is silent.');
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    tester.semantics.tap(find.semantics.byLabel('Power'));
    await tester.pumpAndSettle();
    expect(impacts, hasLength(3));

    update(() => value = false);
    await tester.pumpAndSettle();
    expect(impacts, hasLength(3), reason: 'External updates are silent.');
    final start = tester.getCenter(control);
    final drag = await tester.startGesture(start);
    await drag.moveTo(start + const Offset(40, 0));
    await tester.pump();
    expect(impacts, hasLength(4));
    await drag.moveTo(start + const Offset(45, 0));
    await tester.pump();
    expect(impacts, hasLength(4));
    await drag.moveTo(start);
    await tester.pump();
    expect(impacts, hasLength(5));
    await drag.up();
    await tester.pumpAndSettle();
    expect(value, isFalse);
    expect(impacts, hasLength(5));

    final held = await tester.startGesture(start);
    await tester.pumpAndSettle();
    await held.cancel();
    await tester.pumpAndSettle();
    expect(impacts, hasLength(5));
    update(() => enabled = false);
    await tester.pumpAndSettle();
    await tester.tap(control);
    await tester.pumpAndSettle();
    expect(impacts, hasLength(5));
    update(() {
      enabled = true;
      haptics = false;
    });
    await tester.pumpAndSettle();
    await tester.tap(control);
    await tester.pumpAndSettle();
    expect(value, isTrue);
    expect(impacts, hasLength(5));
    expect(impacts.toSet(), {'HapticFeedbackType.lightImpact'});
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('switch tap, drag, controlled rejection and keyboard', (
    tester,
  ) async {
    var value = false;
    var accept = true;
    var changes = 0;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) => PrismSwitch(
            value: value,
            label: 'Power',
            onChanged: (next) {
              changes++;
              setState(() {
                if (accept) value = next;
              });
            },
          ),
        ),
      ),
    );
    final control = find.byType(PrismSwitch);
    await tester.tap(control);
    await tester.pumpAndSettle();
    expect(value, isTrue);
    expect(changes, 1);
    await tester.drag(control, const Offset(-40, 0));
    await tester.pumpAndSettle();
    expect(value, isFalse);
    expect(changes, 2);
    accept = false;
    await tester.tap(control);
    await tester.pumpAndSettle();
    expect(value, isFalse);
    final node = tester.getSemantics(find.bySemanticsLabel('Power'));
    expect(node.flagsCollection.isToggled, ui.Tristate.isFalse);
    accept = true;
    Focus.of(tester.element(find.byType(ControlThumb))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(value, isTrue);
  });

  testWidgets('touching a control keeps text focus; Tab still reaches it', (
    tester,
  ) async {
    final text = FocusNode();
    final controller = TextEditingController();
    addTearDown(text.dispose);
    addTearDown(controller.dispose);
    var on = false;
    var level = .2;
    var segment = 0;
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) => host(
          StatefulBuilder(
            builder: (context, setState) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                EditableText(
                  controller: controller,
                  focusNode: text,
                  style: const TextStyle(),
                  cursorColor: const Color(0xFF000000),
                  backgroundCursorColor: const Color(0xFF000000),
                ),
                PrismSwitch(
                  value: on,
                  onChanged: (next) => setState(() => on = next),
                ),
                PrismSlider(
                  value: level,
                  onChanged: (next) => setState(() => level = next),
                ),
                PrismSegmentedControl<int>(
                  children: const {0: Text('A'), 1: Text('B')},
                  selectedValue: segment,
                  onValueChanged: (next) => setState(() => segment = next),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    text.requestFocus();
    await tester.pump();
    await tester.tap(find.byType(PrismSwitch));
    await tester.tap(find.byType(PrismSlider));
    await tester.tap(find.text('B'));
    await tester.pumpAndSettle();
    expect((on, level > .2, segment), (true, true, 1));
    expect(text.hasPrimaryFocus, isTrue);

    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.pumpAndSettle();
    expect(text.hasFocus, isFalse);
    expect(on, isFalse);
  });

  for (final mode in NavigationMode.values) {
    testWidgets('slider Up and Down keys under ${mode.name} navigation', (
      tester,
    ) async {
      var value = 5.0;
      await tester.pumpWidget(
        host(
          MediaQuery(
            data: MediaQueryData(navigationMode: mode),
            child: StatefulBuilder(
              builder: (context, setState) => PrismSlider(
                value: value,
                max: 10,
                divisions: 10,
                onChanged: (next) => setState(() => value = next),
              ),
            ),
          ),
          rtl: true,
        ),
      );
      Focus.of(tester.element(find.byType(ControlThumb))).requestFocus();
      final values = <double>[];
      for (final key in [
        LogicalKeyboardKey.arrowUp,
        LogicalKeyboardKey.arrowDown,
        LogicalKeyboardKey.arrowDown,
      ]) {
        await tester.pump();
        await tester.sendKeyEvent(key);
        await tester.pumpAndSettle();
        values.add(value);
      }
      expect(
        values,
        mode == NavigationMode.directional ? [5, 5, 5] : [6, 5, 4],
      );
    });
  }

  testWidgets('slider updates a real range, snaps, cancels and clamps RTL', (
    tester,
  ) async {
    var value = 14.0;
    final starts = <double>[];
    final ends = <double>[];
    Widget build(bool rtl) => host(
      StatefulBuilder(
        builder: (context, setState) => PrismSlider(
          value: value,
          min: 10,
          max: 20,
          divisions: 10,
          label: 'Volume',
          onChanged: (next) => setState(() => value = next),
          onChangeStart: starts.add,
          onChangeEnd: ends.add,
        ),
      ),
      rtl: rtl,
    );
    await tester.pumpWidget(build(false));
    final slider = find.byType(PrismSlider);
    final rect = tester.getRect(slider);
    final gesture = await tester.startGesture(
      Offset(rect.left + 123.7, rect.center.dy),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await gesture.moveBy(const Offset(120, 0));
    await tester.pump(const Duration(milliseconds: 100));
    expect(value, 19);
    await gesture.moveBy(const Offset(-60, 0));
    await tester.pump(const Duration(milliseconds: 100));
    expect(value, 16);
    await gesture.moveBy(const Offset(60, 0));
    await tester.pump(const Duration(milliseconds: 100));
    expect(value, 19);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(starts, [14]);
    expect(ends, [19]);
    await tester.pumpWidget(build(true));
    await tester.drag(slider, const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(value, 20);
    final cancel = await tester.startGesture(tester.getCenter(slider));
    await cancel.moveBy(const Offset(25, 0));
    await tester.pump();
    await cancel.cancel();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(ends.length, 3);
  });

  for (final rtl in [false, true]) {
    testWidgets('slider thumb follows contact each frame, RTL=$rtl', (
      tester,
    ) async {
      var value = .5;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => PrismSlider(
              value: value,
              onChanged: (next) => setState(() => value = next),
            ),
          ),
          rtl: rtl,
        ),
      );
      final thumb = find.descendant(
        of: find.byType(PrismSlider),
        matching: find.byType(RawPrismSurface),
      );
      final start = tester.getCenter(thumb);
      final contact = await tester.startGesture(start);
      await tester.pumpAndSettle();
      for (final offset in [40.0, -50.0, 90.0, 0.0]) {
        await contact.moveTo(start + Offset(offset, 0));
        await tester.pump(const Duration(milliseconds: 16));
        expect(tester.getCenter(thumb).dx, closeTo(start.dx + offset, .01));
        expect(value, closeTo(.5 + offset / 263 * (rtl ? -1 : 1), .0001));
      }
      await contact.up();
      await tester.pumpAndSettle();
      expect(tester.getCenter(thumb), start);
    });
  }

  testWidgets(
    'slider flex follows finger speed both ways and relaxes while held',
    (tester) async {
      var value = .5;
      await tester.pumpWidget(
        host(
          StatefulBuilder(
            builder: (context, setState) => PrismSlider(
              value: value,
              onChanged: (next) => setState(() => value = next),
            ),
          ),
        ),
      );
      final thumb = find.byType(RawPrismSurface);
      final origin = tester.getCenter(thumb);
      var clock = const Duration(seconds: 1);
      final finger = await tester.createGesture();
      await finger.down(origin, timeStamp: clock);
      await tester.pumpAndSettle();
      final held = tester.getRect(thumb).size;
      expect(
        held.width,
        closeTo(57.35, .01),
        reason: 'The knob itself retains its captured 1.55-times held lift.',
      );
      expect(held.height, closeTo(37.2, .01));
      Future<Size> glide(double from, double to, int milliseconds) async {
        for (var i = 1; i <= 8; i++) {
          clock += Duration(milliseconds: milliseconds);
          await finger.moveTo(
            origin + Offset(from + (to - from) * i / 8, 0),
            timeStamp: clock,
          );
          await tester.pump(Duration(milliseconds: milliseconds));
          if (from != 0 || i >= 4) {
            expect(
              tester.getCenter(thumb).dx,
              closeTo(origin.dx + from + (to - from) * i / 8, .01),
            );
          }
        }
        return tester.getRect(thumb).size;
      }

      final slow = await glide(0, 40, 40);
      await tester.pumpAndSettle();
      final fast = await glide(40, -40, 16);
      expect(fast.width, greaterThan(slow.width + 1));
      expect(
        fast.width,
        greaterThan(held.width * 1.07),
        reason: 'A brief fast reversal must produce a visible size change.',
      );
      expect(fast.height, lessThan(slow.height));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(thumb).width,
        closeTo(held.width, .01),
        reason: 'A stationary hold must release speed-induced deformation.',
      );
      final reversed = await glide(-40, 40, 16);
      expect(
        reversed.width,
        greaterThan(held.width + 1),
        reason: 'Flex depends on speed, so both directions stretch the lens.',
      );
      await finger.cancel();
      await tester.pumpAndSettle();
      expect(tester.getSize(thumb), const Size(37, 24));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('segmented tabs commit once on release and expose selection', (
    tester,
  ) async {
    var value = 0;
    var changes = 0;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) => PrismSegmentedControl<int>(
            selectedValue: value,
            children: const {
              0: Text('First'),
              1: Text('Second'),
              2: Text('Third'),
            },
            onValueChanged: (next) => setState(() {
              value = next;
              changes++;
            }),
          ),
        ),
      ),
    );
    final control = find.byType(PrismSegmentedControl<int>);
    final rect = tester.getRect(control);
    final gesture = await tester.startGesture(
      Offset(rect.left + 50, rect.center.dy),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await gesture.moveBy(const Offset(200, 0));
    await tester.pump(const Duration(milliseconds: 500));
    expect(value, 0);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(value, 2);
    expect(changes, 1);
    expect(
      tester.getSemantics(find.text('Third')).flagsCollection.isSelected,
      ui.Tristate.isTrue,
    );
    tester.semantics.tap(find.semantics.byLabel('Second'));
    await tester.pumpAndSettle();
    expect(value, 1);
  });

  testWidgets(
    'disabled controls ignore pointers and expose disabled semantics',
    (tester) async {
      await tester.pumpWidget(
        host(
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrismSwitch(value: true, onChanged: null, label: 'Power'),
              PrismSlider(value: .4, onChanged: null, label: 'Volume'),
              PrismSegmentedControl<int>(
                selectedValue: 0,
                onValueChanged: null,
                children: {0: Text('First'), 1: Text('Second')},
              ),
            ],
          ),
        ),
      );
      for (final label in ['Power', 'Volume', 'First', 'Second']) {
        expect(
          tester
              .getSemantics(find.bySemanticsLabel(label))
              .flagsCollection
              .isEnabled,
          ui.Tristate.isFalse,
        );
      }
      await tester.drag(find.byType(PrismSlider), const Offset(100, 0));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Reduce Motion and disposal leave no active animation', (
    tester,
  ) async {
    await tester.pumpWidget(
      host(PrismSwitch(value: false, onChanged: (_) {}), reduced: true),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(PrismSwitch)),
    );
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    await gesture.cancel();
    await tester.pumpWidget(host(PrismSwitch(value: false, onChanged: (_) {})));
    final held = await tester.startGesture(
      tester.getCenter(find.byType(PrismSwitch)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpWidget(const SizedBox.shrink());
    await held.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
  testWidgets('a control removed mid-gesture ignores the release', (
    tester,
  ) async {
    final controls = [
      PrismSwitch(value: false, onChanged: (_) {}),
      PrismSlider(value: .5, onChanged: (_) {}),
      PrismSegmentedControl<int>(
        children: const {0: Text('A'), 1: Text('B')},
        selectedValue: 0,
        onValueChanged: (_) {},
      ),
    ];
    for (final control in controls) {
      for (final (drag, cancel) in [
        (false, false),
        (true, false),
        (true, true),
      ]) {
        await tester.pumpWidget(host(control));
        final finger = await tester.startGesture(
          tester.getCenter(find.byWidget(control)),
        );
        await tester.pump(const Duration(milliseconds: 50));
        if (drag) await finger.moveBy(const Offset(30, 0));
        await tester.pump();
        await tester.pumpWidget(host(const SizedBox()));
        if (drag) await finger.moveBy(const Offset(10, 0));
        await (cancel ? finger.cancel() : finger.up());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
  });
  testWidgets('a control recovers on the next down when a contact never ends', (
    tester,
  ) async {
    var value = false;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) => PrismSwitch(
            value: value,
            onChanged: (next) => setState(() => value = next),
          ),
        ),
      ),
    );
    final control = find.byType(PrismSwitch);
    final lost = await tester.startGesture(
      tester.getCenter(control),
      pointer: 1,
    );
    await tester.pump();
    await tester.tap(control, pointer: 2);
    await tester.pumpAndSettle();
    expect(value, isTrue);
    await lost.up();
    await tester.pumpAndSettle();
    expect(value, isTrue);
  });
  testWidgets('slider impacts once when accepted user input reaches an end', (
    tester,
  ) async {
    final impacts = <Object?>[];
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          impacts.add(call.arguments);
        }
        return null;
      });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    var value = 50.0;
    var accept = true;
    bool? haptics;
    PrismSliderStyle? themeStyle;
    late StateSetter update;
    await tester.pumpWidget(
      host(
        StatefulBuilder(
          builder: (context, setState) {
            update = setState;
            return PrismTheme(
              data: PrismThemeData(slider: themeStyle),
              child: PrismSlider(
                value: value,
                min: 10,
                max: 90,
                label: 'Level',
                onChanged: (next) {
                  if (accept) setState(() => value = next);
                },
                style: PrismSliderStyle(haptics: haptics),
              ),
            );
          },
        ),
      ),
    );
    final slider = find.byType(PrismSlider);
    Offset thumb() {
      final rect = tester.getRect(slider);
      return Offset(
        rect.left + 18.5 + (rect.width - 37) * (value - 10) / 80,
        rect.center.dy,
      );
    }

    var drag = await tester.startGesture(thumb());
    final start = thumb();
    await drag.moveTo(start + const Offset(30, 0));
    await tester.pump();
    expect(impacts, isEmpty);
    await drag.moveTo(start + const Offset(400, 0));
    await tester.pump();
    expect(value, 90);
    expect(impacts, ['HapticFeedbackType.lightImpact']);
    await drag.moveTo(start + const Offset(500, 0));
    await tester.pump();
    expect(impacts, hasLength(1));
    await drag.moveTo(start + const Offset(100, 0));
    await tester.pump();
    expect(value, lessThan(90));
    await drag.moveTo(start + const Offset(400, 0));
    await tester.pump();
    expect(impacts, hasLength(2));
    await drag.up();
    await tester.pumpAndSettle();
    expect(impacts, hasLength(2), reason: 'Release adds no pulse.');

    update(() => value = 10);
    await tester.pumpAndSettle();
    update(() => value = 90);
    await tester.pumpAndSettle();
    update(() => value = 50);
    await tester.pumpAndSettle();
    expect(impacts, hasLength(2));

    drag = await tester.startGesture(thumb());
    await drag.moveTo(thumb() + const Offset(60, 0));
    await tester.pump();
    await drag.cancel();
    await tester.pumpAndSettle();
    update(() => value = 90);
    await tester.pumpAndSettle();
    expect(impacts, hasLength(2));

    update(() => value = 50);
    await tester.pumpAndSettle();
    accept = false;
    drag = await tester.startGesture(thumb());
    await drag.moveTo(thumb() + const Offset(400, 0));
    await tester.pump();
    await drag.up();
    await tester.pumpAndSettle();
    expect(value, 50);
    expect(impacts, hasLength(2));
    accept = true;

    update(() => value = 14);
    await tester.pumpAndSettle();
    tester.semantics.decrease(find.semantics.byLabel('Level'));
    await tester.pumpAndSettle();
    expect(value, 10);
    expect(impacts, hasLength(3));
    tester.semantics.decrease(find.semantics.byLabel('Level'));
    await tester.pumpAndSettle();
    expect(impacts, hasLength(3), reason: 'Already at the end.');

    update(() {
      value = 86;
      themeStyle = const PrismSliderStyle(haptics: false);
    });
    await tester.pumpAndSettle();
    tester.semantics.increase(find.semantics.byLabel('Level'));
    await tester.pumpAndSettle();
    expect(value, 90);
    expect(impacts, hasLength(3));
    update(() {
      value = 86;
      haptics = true;
    });
    await tester.pumpAndSettle();
    tester.semantics.increase(find.semantics.byLabel('Level'));
    await tester.pumpAndSettle();
    expect(impacts, hasLength(4));
    update(() {
      value = 86;
      haptics = false;
      themeStyle = null;
    });
    await tester.pumpAndSettle();
    tester.semantics.increase(find.semantics.byLabel('Level'));
    await tester.pumpAndSettle();
    expect(value, 90);
    expect(impacts, hasLength(4));
    expect(impacts.toSet(), {'HapticFeedbackType.lightImpact'});
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('theme slider haptics false is respected', (tester) async {
    final impacts = <Object?>[];
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          impacts.add(call.arguments);
        }
        return null;
      });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    var value = .95;
    await tester.pumpWidget(
      host(
        PrismTheme(
          data: const PrismThemeData(slider: PrismSliderStyle(haptics: false)),
          child: StatefulBuilder(
            builder: (context, setState) => PrismSlider(
              value: value,
              label: 'Level',
              onChanged: (next) => setState(() => value = next),
            ),
          ),
        ),
      ),
    );
    tester.semantics.increase(find.semantics.byLabel('Level'));
    await tester.pumpAndSettle();
    expect(value, 1);
    expect(impacts, isEmpty);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
