# Native menus

On iOS 17.4+ the plugin builds a real `UIMenu` from a Dart model and UIKit
presents it. Elsewhere (Android, older iOS, widget tests) the same model opens
a Material menu that works inside a `CupertinoApp` too. Customize the model,
never the popup: do not recreate an iOS menu in Flutter, and do not reach for
`showMenu`, `CupertinoContextMenu` or a popup package on iOS.

## The model

```dart
final menu = PrismMenu(
  children: [
    const PrismMenuAction<String>(
      title: 'Copy',
      subtitle: 'As plain text',
      value: 'copy',
      icon: PrismMenuSfSymbol('doc.on.doc'),
    ),
    PrismMenuSection(
      title: 'Sort by',
      singleSelection: true,
      children: [
        PrismMenuAction<String>(
          title: 'Date',
          value: 'date',
          state: sortByDate
              ? PrismMenuElementState.on
              : PrismMenuElementState.off,
        ),
        PrismMenuAction<String>(
          title: 'Name',
          value: 'name',
          state: sortByDate
              ? PrismMenuElementState.off
              : PrismMenuElementState.on,
        ),
      ],
    ),
    const PrismMenuDivider(),
    const PrismMenuAction<String>(
      title: 'Delete',
      value: 'delete',
      destructive: true,
      icon: PrismMenuSfSymbol('trash'),
    ),
  ],
);
```

- `PrismMenuAction<T>`: `title`, `subtitle`, `value` (reported to
  `onSelected` of the trigger), its own `onSelected` callback, `icon`,
  `state` (`on` shows a checkmark, `mixed`), `destructive`, `enabled`,
  `hidden`, `keepsMenuPresented`.
- `PrismMenuSection` groups items under an optional title; `singleSelection`
  makes them one exclusive group. `PrismSubmenu` nests a menu and also takes
  `subtitle`. `PrismMenuDivider` separates. `PrismMenuDeferred(loader: ...)`
  loads items when the menu opens.
- Icons: `PrismMenuSfSymbol('name')` with optional weight, scale, rendering
  mode and palette; `PrismMenuImage(bytes)` for a bitmap, with `pixelRatio`
  set to its pixels per point (3 for a 3x bitmap). The fallback menu
  draws an SF Symbol as a small dot, so pass a `PrismMenuImage` if icons must
  show on Android.

## Triggers

| Trigger | Use |
| --- | --- |
| `PrismButton.menu(label:, menu:, onSelected:)` | A glass button that opens the menu on tap |
| `PrismToolbarItem.menu(label:, menu:, icon:, onSelected:)` | The same in a toolbar or scaffold |
| `primaryAction:` on either | Tap runs the action, long press opens the menu (iOS `Menu(primaryAction:)`) |
| `PrismScaffold(titleMenu:, onTitleMenuSelected:)` | The navigation title opens the menu, with the native chevron |
| Holding the back button | History of earlier pages, built in |
| `PrismMenuRegion(menu:, child:, trigger:)` | A non-control visual (image, card, row) opening on tap or long press |
| `PrismMenuRegion.builder(menu:, builder: (context, show) => ...)` | A control that already owns its gestures calls `show` |
| `prismMenus.show<T>(context:, menu:)` | Imperative; completes with the chosen value or null |

```dart
PrismButton.menu(
  label: 'Compose',
  icon: const Icon(CupertinoIcons.square_pencil),
  menu: composeMenu,
  primaryAction: newMessage,
  onSelected: handleCompose,
)
```

```dart
PrismMenuRegion(
  menu: photoMenu,
  trigger: PrismMenuTrigger.longPress,
  onSelected: handlePhoto,
  child: Semantics(
    label: 'Photo',
    child: Image.asset('photo.jpg', width: 120, height: 120),
  ),
)
```

```dart
PrismMenuRegion.builder(
  menu: rowMenu,
  trigger: PrismMenuTrigger.longPress,
  builder: (context, show) =>
      PrismButton(label: 'Open', onPressed: open, onLongPress: show),
)
```

- Menus opened by a button, toolbar item or region close when that widget is
  removed, and their callbacks stop. Menus from `prismMenus.show` do not; use
  a region when the menu belongs to a widget.
- A region becomes one accessible element labelled by its child, so give an
  image child a semantic label, and make the visual at least 44 points.
  Long-press triggers and `primaryAction` add a "Show menu" accessibility
  action automatically.
- Do not put a `GestureDetector` around a menu trigger, and do not wrap a
  `PrismButton.menu` in a `PrismMenuRegion`.
- Native menus close when the window resizes, as UIKit's do.
- `await prismMenus.supportsNativeMenu` reports whether the UIKit bridge is
  available; `prismMenus.events` streams presented, action and dismissed
  events.
