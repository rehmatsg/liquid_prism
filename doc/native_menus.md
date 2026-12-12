# Native popup menus

Liquid Prism includes a merged UIKit menu bridge (MIT-licensed; see [LICENSE-liquid-menu](../LICENSE-liquid-menu)). On iOS 17.4+, UIKit builds and presents a real `UIMenu` through an invisible `UIButton` and `performPrimaryAction()`. On older iOS versions and other platforms, the same model renders with Flutter's Material `showMenu`.

```dart
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:material_ui/material_ui.dart' show Icons;

final menu = PrismMenu(
  children: [
    PrismMenuAction<String>(
      title: 'Favorite',
      value: 'favorite',
      icon: const PrismMenuSfSymbol('heart', fallback: Icons.favorite),
      onSelected: () => saveFavorite(),
    ),
    const PrismMenuDivider(),
    const PrismMenuAction<String>(
      title: 'Delete',
      value: 'delete',
      destructive: true,
      icon: PrismMenuSfSymbol('trash', fallback: Icons.delete),
    ),
  ],
);

PrismButton.menu(
  label: 'More options',
  menu: menu,
  onSelected: (value) => handleResult(value),
  child: const Text('More'),
)

PrismToolbar.group(
  items: [
    PrismToolbarItem.menu(
      label: 'More options',
      menu: menu,
      icon: const Icon(CupertinoIcons.ellipsis),
    ),
  ],
)
```

## Triggers & imperative presentation

- `PrismButton.menu` and `PrismToolbarItem.menu` own activation and anchor the popup to the button or toolbar item bounds. They are built on `PrismMenuRegion.builder` and close their menu the same way when removed.
- Give `PrismButton.menu` or `PrismToolbarItem.menu` a `primaryAction` to run it on tap and open the menu on long press, like SwiftUI's `Menu(_:content:primaryAction:)` or a `UIButton` with a menu and `showsMenuAsPrimaryAction` off. The button stays one accessible element: its tap action runs `primaryAction`, and a "Show menu" custom action (from `PrismLocalizations.showMenuActionLabel`) opens the menu. The long press presents the same native menu as a tap does without a primary action.

```dart
PrismButton.menu(
  label: 'Compose',
  menu: composeMenu,
  primaryAction: newMessage,
  onSelected: handleComposeChoice,
  icon: const Icon(CupertinoIcons.square_pencil),
)
```
- `PrismMenuRegion` wraps a custom visual that is not already a control, such as an icon, image or card, for tap or long-press menus (`PrismMenuTrigger.tap` / `PrismMenuTrigger.longPress`, anchored to `PrismMenuAnchorMode.triggerRect` or `PrismMenuAnchorMode.tapPoint`). The region owns the gesture and becomes one accessible element labelled by its child: a button for a tap trigger, or an element with a long-press action and a "Show menu" custom action for a long-press trigger. Give an icon or image child a semantic label. The region keeps the visual's size, so make the visual at least 44 pt square. A menu a region opened closes when the region is removed.
- `PrismMenuRegion.builder` provides a `show` callback for triggers that already own their gesture recognizer. Use it for a control, such as a button whose long press opens a menu: `PrismButton(onPressed: ..., onLongPress: show)` keeps the tap action, and the button stays the only accessible element. Pass `trigger: PrismMenuTrigger.longPress` while the control's long press is enabled so the region adds the "Show menu" custom action to it. For a button that opens a menu on tap, or on long press beside a primary action, use `PrismButton.menu`.
- `PrismBackButton`, including the one a scaffold implies, opens a menu of the earlier pages on long press and pops to the chosen one. Name pages with `PrismScaffold.historyTitle` or the route's title; see [the back button](components/chrome_and_transitions.md#adaptive-layout).
- `PrismScaffold.titleMenu` and `PrismSliverAppBar.titleMenu` turn the inline navigation title into a menu trigger with the native chevron indicator, like SwiftUI's `toolbarTitleMenu`. They open the menu through `PrismMenuRegion` and report the value to `onTitleMenuSelected`.
- `prismMenus.show(context: ..., menu: ...)` and `prismMenus.showAt(position, context: ..., menu: ...)` present imperatively and complete with the selected action's value (or null on dismissal). They do not close when `context` unmounts; use `PrismMenuRegion.builder` for a menu that should belong to a widget.

## Menu elements & icons

Supported elements: `PrismMenuAction`, `PrismMenuDivider`, `PrismMenuSection`, `PrismSubmenu`, and `PrismMenuDeferred` (async display-time items).

`PrismMenuAction`, `PrismSubmenu` and `PrismMenuDeferred` take an optional `subtitle`, a secondary line under the title. Natively it is `UIMenuElement.subtitle`; the Flutter fallback draws it under the row title in the secondary label color. The fallback loads deferred elements before it opens, so it never shows a deferred element's own row or subtitle.

```dart
const PrismMenuAction<String>(
  title: 'Copy',
  subtitle: 'As plain text',
  value: 'copy',
  icon: PrismMenuSfSymbol('doc.on.doc'),
)
```

Supported icons:

- `PrismMenuSfSymbol`, with `PrismSymbolWeight`, `PrismSymbolScale`, `PrismSymbolRenderingMode` and palette colors. Its optional `fallback` `IconData` is what the Flutter fallback draws; without one the fallback row has no icon.
- `PrismMenuImage`, encoded bitmap bytes, drawn by both menus. Set `pixelRatio` to the bitmap's pixels per point, such as 3 for a bitmap drawn for a 3x screen, so it shows at its point size.
- `PrismMenuIconData`, a Flutter `IconData` drawn only by the fallback; native menus show no image for it.

Give every symbol a `fallback` so menus off iOS show distinct icons.

The fallback shows `PrismMenu.title` as a header above the rows, heads an opened submenu with the submenu's title, and draws a destructive submenu in the destructive color. `prismMenus.isPresented` is true while a native or fallback menu is open or loading its rows, and `prismMenus.dismiss()` closes either.

Check `prismMenus.supportsNativeMenu` for iOS 17.4+ native capability after the lazy handshake.

To test screens with menus, use `PrismFakeMenuPlatform` from `package:liquid_prism/testing.dart`; see [Testing](testing.md).

## Color picker bridge

`PrismColorWell` presents `UIColorPickerViewController` through the same plugin,
on its own channels: `liquid_prism/color_picker` takes `present` (a picker id
minted like menu ids, the color as extended sRGB `[r, g, b, a]`,
`supportsAlpha`, `title`, the menu anchor map and `appearance`) and `dismiss`
(the picker id), and `liquid_prism/color_picker/events` sends `changed` and
`dismissed` events with the picker id and color. Native keeps one picker up:
presenting another finishes the first, and every picker sends exactly one
`dismissed`, whether the person closes it, the popover or sheet is swiped
away, another replaces it or Dart dismisses it. Dart keeps one session
(`ColorPickerEngine` in `lib/src/controls/color_picker_bridge.dart`), ignores
events for any other id, and a well that is removed or disabled dismisses its
own picker without hearing from it again. Off iOS the bridge is never called.

## Native tests

The root `Package.swift` hosts unit tests for the Flutter-free UIKit core in the
Swift 6 language mode, so concurrency diagnostics fail the build. Its target
compiles every file under `ios/liquid_prism/Sources/liquid_prism/` except the
ones that import Flutter, which it excludes by name;
`test/tooling/test_swift_package.py` fails when that list drifts. Keep wire
decoding that tests need (such as `WireDecoding.swift`) free of Flutter types
and leave only the channel glue in Flutter files.

The plugin's own manifest (`ios/liquid_prism/Package.swift`) and podspec build
every source, the channel glue included, in the Swift 6 language mode too, so
building the example app checks the Flutter files. Flutter's channel protocols
carry no actor annotations: channel handlers are `@MainActor` classes with
`@preconcurrency` conformances, and `WireModels.swift` holds the one
`@preconcurrency import Flutter`, for the `FlutterMethodNotImplemented` sentinel.

```sh
xcodebuild test -scheme liquid_prism-Package \
  -destination 'platform=iOS Simulator,id=<simulator-id>'
```
