# Testing apps that use Liquid Prism

`package:liquid_prism/testing.dart` lets an app's widget tests reset Liquid
Prism's global state, fake the native menu and color picker, and report system
chrome, without importing `lib/src` or naming plugin channels. Import it from
tests only; it depends on nothing beyond the package itself.

## Setup

Prism keeps a few app-lifetime notifiers (display headroom, the iOS version and
system chrome). Create them before leak tracking starts, so tracking does not
report them, in `test/flutter_test_config.dart`:

```dart
import 'dart:async';

import 'package:leak_tracker_flutter_testing/leak_tracker_flutter_testing.dart';
import 'package:liquid_prism/testing.dart';

FutureOr<void> testExecutable(FutureOr<void> Function() testMain) {
  PrismTesting.ensureInitialized();
  LeakTesting.enable();
  return testMain();
}
```

Call `PrismTesting.reset()` in `setUp` or `tearDown`. It closes open menus and
color pickers, restores the plugin bridges, and clears anything reported with
`setSystemChrome` or `setIOSVersion`. Under `flutter test`, `reset()` installs
`PrismFakeMenuPlatform(nativeMenus: false)` so menus still open in the Flutter
fallback on `TargetPlatform.iOS` without extra setup; on a real or integration
test binding it restores the native menu channel.

## Menus

`PrismFakeMenuPlatform` stands in for UIKit. Install it with
`PrismTesting.setMenuPlatform`; menus then take the native path on any host
platform, and the fake records each one and acts for the person using it:

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/testing.dart';

void main() {
  late PrismFakeMenuPlatform menus;

  setUp(() {
    PrismTesting.reset();
    PrismTesting.setMenuPlatform(menus = PrismFakeMenuPlatform());
  });

  testWidgets('archiving from the menu', (tester) async {
    String? chosen;
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) => Center(
          child: PrismButton.menu(
            label: 'Options',
            menu: const PrismMenu(
              children: [
                PrismMenuAction<String>(title: 'Archive', value: 'archive'),
              ],
            ),
            onSelected: (value) => chosen = value as String?,
            child: const Text('Options'),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Options'));
    await tester.pump();
    expect(menus.current?.children, hasLength(1));

    await menus.select('Archive');
    await tester.pump();
    expect(chosen, 'archive');
  });
}
```

- `presented` lists every menu opened natively with its anchor; `current` is
  the open one.
- `select(title)` picks the first enabled, visible action with that title,
  looking inside sections, submenus and deferred elements, and closes the menu
  unless the action keeps it presented. It throws a `StateError` when nothing
  matches.
- `dismiss()` closes the menu without a selection.
- `PrismFakeMenuPlatform(nativeMenus: false)` sends every menu to the Flutter
  fallback instead, on any host platform. The fallback is an ordinary popup:
  find its rows and tap them.

`prismMenus.isPresented` and `prismMenus.dismiss()` cover both paths.

In an integration test on an iOS device or simulator, where the real menu is
open, `PrismTesting.selectMenuAction(id)` selects the action whose
`PrismMenuAction.id` is `id`.

## Color wells

`PrismFakeColorPicker` stands in for `UIColorPickerViewController`. Install it
with `PrismTesting.setColorPicker`. `presented` records the color, title and
alpha support of each picker a well opened; `change(color)` reports a new
selection to `onChanged`, and `dismiss([color])` closes the picker and reports
its final color to `onChangeEnd`. `PrismFakeColorPicker(available: false)`
refuses to open, so wells run their `onFallback`.

## System chrome

`PrismTesting.setSystemChrome(data, ...)` reports a `PrismSystemChromeData`
together with Reduce Transparency, the glass tint amount, the Dynamic Island
frame and the hinge angle, as the plugin would on a device. Each call replaces
the whole report and reaches `PrismSystemChrome`, `PrismPlatform` and every
scaffold at once, on any host platform. `PrismTesting.setIOSVersion` sets
`PrismPlatform.iosVersion`, which gates features such as vertical bars.

```dart
PrismTesting.setIOSVersion(const PrismOSVersion(27, 1));
PrismTesting.setSystemChrome(
  const PrismSystemChromeData(verticalBarEdge: AxisDirection.right),
);
```
