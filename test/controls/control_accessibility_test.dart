import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/menu/menu_engine.dart';
import 'package:liquid_prism/src/menu/menu_platform_interface.dart';

import '../menu/fake_platform.dart';

typedef _Control = Widget Function({
  required bool enabled,
  FocusNode? focusNode,
  bool autofocus,
  ValueChanged<bool>? onFocusChange,
  MouseCursor? mouseCursor,
});

const _menu = PrismMenu(children: [PrismMenuAction<Object?>(title: 'Copy')]);

final _controls = <String, _Control>{
  'switch':
      ({
        required enabled,
        focusNode,
        autofocus = false,
        onFocusChange,
        mouseCursor,
      }) => PrismSwitch(
        value: false,
        onChanged: enabled ? (_) {} : null,
        focusNode: focusNode,
        autofocus: autofocus,
        onFocusChange: onFocusChange,
        mouseCursor: mouseCursor,
      ),
  'slider':
      ({
        required enabled,
        focusNode,
        autofocus = false,
        onFocusChange,
        mouseCursor,
      }) => SizedBox(
        width: 200,
        child: PrismSlider(
          value: .5,
          onChanged: enabled ? (_) {} : null,
          focusNode: focusNode,
          autofocus: autofocus,
          onFocusChange: onFocusChange,
          mouseCursor: mouseCursor,
        ),
      ),
  'segmented control':
      ({
        required enabled,
        focusNode,
        autofocus = false,
        onFocusChange,
        mouseCursor,
      }) => PrismSegmentedControl<int>(
        children: const {0: Text('One'), 1: Text('Two')},
        selectedValue: 0,
        onValueChanged: enabled ? (_) {} : null,
        focusNode: focusNode,
        autofocus: autofocus,
        onFocusChange: onFocusChange,
        mouseCursor: mouseCursor,
      ),
  'title':
      ({
        required enabled,
        focusNode,
        autofocus = false,
        onFocusChange,
        mouseCursor,
      }) => PrismTitle(
        onPressed: enabled ? () {} : null,
        focusNode: focusNode,
        autofocus: autofocus,
        onFocusChange: onFocusChange,
        mouseCursor: mouseCursor,
        child: const Text('Inbox'),
      ),
  'color well':
      ({
        required enabled,
        focusNode,
        autofocus = false,
        onFocusChange,
        mouseCursor,
      }) => PrismColorWell(
        color: const Color(0xFF0088FF),
        label: 'Tint',
        onChanged: enabled ? (_) {} : null,
        fallback: () {},
        focusNode: focusNode,
        autofocus: autofocus,
        onFocusChange: onFocusChange,
        mouseCursor: mouseCursor,
      ),
  'menu region':
      ({
        required enabled,
        focusNode,
        autofocus = false,
        onFocusChange,
        mouseCursor,
      }) => PrismMenuRegion(
        menu: _menu,
        focusNode: focusNode,
        autofocus: autofocus,
        onFocusChange: onFocusChange,
        mouseCursor: mouseCursor,
        child: const SizedBox(width: 60, height: 44, child: Text('Edit')),
      ),
};

const _target = Key('target');

Widget _app(Widget child) => CupertinoApp(
  home: Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [KeyedSubtree(key: _target, child: child)],
    ),
  ),
);

FocusNode _node(String debugLabel) {
  final node = FocusNode(debugLabel: debugLabel);
  addTearDown(node.dispose);
  return node;
}

Future<MouseCursor?> _cursorOver(WidgetTester tester) async {
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
  await mouse.addPointer(location: tester.getCenter(find.byKey(_target)));
  await tester.pump();
  final cursor = RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(
    1,
  );
  await mouse.removePointer();
  return cursor;
}

void main() {
  late FakePrismMenuPlatform platform;

  setUp(() {
    platform = FakePrismMenuPlatform();
    PrismMenuPlatform.instance = platform;
    PrismMenuEngine.instance.resetForTests();
    PrismMenuEngine.debugTargetPlatformOverride = .iOS;
  });

  tearDown(() {
    PrismMenuEngine.debugTargetPlatformOverride = null;
  });

  for (final MapEntry(key: name, value: control) in _controls.entries) {
    testWidgets('a $name takes focus on mount and in traversal', (
      tester,
    ) async {
      final mounted = _node('$name autofocus');
      final changes = <bool>[];
      await tester.pumpWidget(
        _app(
          control(
            enabled: true,
            focusNode: mounted,
            autofocus: true,
            onFocusChange: changes.add,
          ),
        ),
      );
      await tester.pump();
      expect(mounted.hasFocus, isTrue);
      expect(changes, [true]);

      final before = _node('before $name');
      final traversed = _node('$name traversal');
      await tester.pumpWidget(
        _app(
          Column(
            children: [
              Focus(focusNode: before, child: const SizedBox(height: 10)),
              control(enabled: true, focusNode: traversed),
            ],
          ),
        ),
      );
      before.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(traversed.hasFocus, isTrue);
    });

    testWidgets('a $name defers its cursor or shows the one it is given', (
      tester,
    ) async {
      await tester.pumpWidget(_app(control(enabled: true)));
      expect(await _cursorOver(tester), SystemMouseCursors.basic);

      await tester.pumpWidget(
        _app(control(enabled: true, mouseCursor: SystemMouseCursors.help)),
      );
      expect(await _cursorOver(tester), SystemMouseCursors.help);
    });
  }

  for (final name in ['switch', 'slider', 'segmented control', 'color well']) {
    testWidgets('a disabled $name shows the basic cursor and takes no focus', (
      tester,
    ) async {
      final control = _controls[name]!;
      final node = _node('disabled $name');
      await tester.pumpWidget(
        _app(control(enabled: false, focusNode: node, autofocus: true)),
      );
      await tester.pump();
      expect(node.hasFocus, isFalse);
      expect(await _cursorOver(tester), SystemMouseCursors.basic);
    });
  }

  testWidgets('a disabled button shows the basic cursor', (tester) async {
    await tester.pumpWidget(
      _app(const PrismButton(label: 'Send', onPressed: null)),
    );
    expect(await _cursorOver(tester), SystemMouseCursors.basic);
  });

  testWidgets('a long-press menu region defers its cursor', (tester) async {
    await tester.pumpWidget(
      _app(
        const PrismMenuRegion(
          menu: _menu,
          trigger: .longPress,
          child: SizedBox(width: 60, height: 44, child: Text('Photo')),
        ),
      ),
    );
    expect(await _cursorOver(tester), SystemMouseCursors.basic);
  });

  testWidgets('keyboard activation opens a focused menu region', (
    tester,
  ) async {
    final node = _node('menu region');
    await tester.pumpWidget(
      _app(
        _controls['menu region']!(
          enabled: true,
          focusNode: node,
          autofocus: true,
        ),
      ),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(platform.shows, hasLength(1));
    expect(platform.shows.single.anchor['type'], 'rect');
  });

  testWidgets('arrow keys move a focused segmented control', (tester) async {
    final node = _node('segments');
    final proposed = <int>[];
    await tester.pumpWidget(
      _app(
        PrismSegmentedControl<int>(
          children: const {0: Text('One'), 1: Text('Two'), 2: Text('Three')},
          selectedValue: 0,
          onValueChanged: proposed.add,
          focusNode: node,
          autofocus: true,
        ),
      ),
    );
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    expect(proposed, [1]);
  });

  testWidgets('a loading button announces its busy state', (tester) async {
    Future<SemanticsNode> button({required bool loading}) async {
      await tester.pumpWidget(
        _app(
          PrismButton(
            label: 'Send',
            icon: const Icon(CupertinoIcons.paperplane),
            isLoading: loading,
            onPressed: () {},
          ),
        ),
      );
      return tester.getSemantics(find.byType(PrismButton));
    }

    final idle = await button(loading: false);
    expect(idle.label, 'Send');
    expect(idle.value, isEmpty);
    final busy = await button(loading: true);
    expect(busy.label, 'Send');
    expect(busy.value, const PrismDefaultLocalizations().loadingButtonValue);
    expect(busy.childrenCount, 0);
  });
}
