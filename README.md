![Liquid Prism glass wordmark](https://raw.githubusercontent.com/rehmatsg/liquid_prism/v2.6.0/assets/liquid-prism-4k.png)

# Liquid Prism

[![CI](https://github.com/rehmatsg/liquid_prism/actions/workflows/ci.yml/badge.svg)](https://github.com/rehmatsg/liquid_prism/actions/workflows/ci.yml)
[![style: very good analysis](https://img.shields.io/badge/style-very_good_analysis-B22C89.svg)](https://pub.dev/packages/very_good_analysis)
[![License: BSD-3-Clause & MIT](https://img.shields.io/badge/license-BSD--3--Clause%20%26%20MIT-blue.svg)](LICENSE)
[![Flutter 3.50+](https://img.shields.io/badge/flutter-3.50%2B-02569B.svg)](https://flutter.dev)

Liquid Glass for Flutter. Real refraction, spring-driven controls and iOS-style app chrome, drawn live by Impeller shaders.

[Watch showcase demo](https://github.com/user-attachments/assets/c1c36e8f-bc7d-4ae6-a1e7-16f4db04fd5c)

- **Looks native.** Defaults are measured against iOS, down to margins, springs and haptics.
- **A full kit.** Surfaces, buttons, switches, sliders, tab bars, toolbars, search and an adaptive scaffold.
- **Real iOS menus.** Popups are actual `UIMenu`s on iOS, not imitations.
- **Yours to style.** Theme the whole app once, or override a single widget.

---

## Install

Requires **Flutter 3.50+ / Dart 3.14+**. Add Liquid Prism from GitHub, pinned to a release tag:

```yaml
dependencies:
  liquid_prism:
    git:
      url: https://github.com/rehmatsg/liquid_prism.git
      ref: v2.6.0
```

Then run `flutter pub get`. Upgrading from `1.x`? See the [2.0 migration guide](doc/migration-2.0.md). From `0.x`, start with the [1.0 migration guide](doc/migration-1.0.md). The [changelog](CHANGELOG.md) has every change.

---

## Quick start

Replace `lib/main.dart` in a new Flutter project with this, then run it on an iPhone, the iOS Simulator or an Android phone:

```dart
import 'package:liquid_prism/liquid_prism.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prism.initialize();
  runApp(const MaterialApp(home: SwatchesPage()));
}

class SwatchesPage extends StatelessWidget {
  const SwatchesPage({super.key});

  @override
  Widget build(BuildContext context) {
    const colors = Colors.primaries;
    return PrismScaffold(
      title: const Text('Swatches'),
      toolbar: [
        PrismToolbarItem(
          label: 'Shuffle',
          icon: const Icon(Icons.shuffle),
          onPressed: () {},
        ),
      ],
      bottomBar: PrismButton(label: 'New swatch', onPressed: () {}),
      slivers: [
        SliverList.builder(
          itemCount: colors.length,
          itemBuilder: (context, index) => Container(
            height: 160,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [colors[index], colors[(index + 4) % colors.length]],
              ),
            ),
            child: const PrismSurface(
              shape: PrismShape.circle,
              child: SizedBox.square(
                dimension: 88,
                child: Icon(Icons.auto_awesome, size: 36),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
```

[Watch quick start demo](https://github.com/user-attachments/assets/f5938eb2-d536-4be5-b524-5661a063e627)

You get a glass title bar with a toolbar button, a glass circle on every swatch and a glass button floating at the bottom. Scroll, and the colours bend through the glass.

`Prism.initialize()` loads the shaders before the first frame. Glass bends and blurs what is painted behind it, so put it over content: over a flat colour it shows little more than its rim. `material_ui` is already in a new project's `pubspec.yaml`; the snippets below use it for icons too.

---

## Platform support

| Platform | Glass | Popup menus | Status |
| --- | --- | --- | --- |
| iOS 15+ | Shader glass | Native `UIMenu` on iOS 17.4+, Material popup menu before | Supported |
| Android with Impeller (Flutter's default from API 29) | Shader glass | Material popup menu | Supported |
| Android without Impeller | Frosted fallback | Material popup menu | Supported |
| macOS, Windows, Linux | Shader glass under Impeller | Material popup menu | Runs, not tested |
| Web | Frosted fallback | Material popup menu | Runs, not tested |

Shader glass refracts, disperses and lights its rim. The frosted fallback is a tinted blur with a hairline rim; layout, gestures and accessibility are the same. Following the device's Liquid Glass and Reduce Transparency settings, the native colour picker, HDR rims, pull to refresh from the Dynamic Island and the iPhone Duo layout are iOS only. CI builds the example for iOS and Android and runs the Dart and iOS plugin tests; nothing is built for desktop or web, which are not part of the support contract. See [platform integration](doc/platform_integration.md).

---

## Glass

### Clear glass

Pick a material: `regular`, `clear` or `identity`. Add `.tint(color)` for colour and `.interactive()` for a springy press.

[Watch clear glass demo](https://github.com/user-attachments/assets/f1a16986-6e99-4e9a-8d4b-743c36071e34)

```dart
const PrismSurface(
  glass: PrismGlass.clear,
  shape: PrismShape.rect(cornerRadius: 30),
  child: SizedBox(width: 220, height: 126),
)
```

### Shapes

Rounded rectangles, circles and capsules, with continuous corners by default.

[Watch shapes demo](https://github.com/user-attachments/assets/dc38f03f-e33a-458a-971f-b336fafcb5c2)

```dart
PrismSurface(
  glass: PrismGlass.clear.interactive(),
  shape: PrismShape.circle,
  child: const SizedBox.square(
    dimension: 78,
    child: Icon(Icons.add),
  ),
)
```

### Follows the iPhone's Liquid Glass setting

iOS lets people choose how clear or tinted Liquid Glass is. Prism reads that setting and matches it, so your app looks like the rest of their phone. No code needed.

<p align="center">
  <img src="https://raw.githubusercontent.com/rehmatsg/liquid_prism/v2.6.0/assets/readme/iphone-glass-setting.png" alt="The same screen with the iOS Liquid Glass setting at clear and at tinted: the glass search bar is see-through on the left and frosted on the right" />
</p>

Want one look everywhere? Pin it:

```dart
PrismTheme(
  data: const PrismThemeData(glassTint: 0.5),
  child: myApp,
)
```

### Glass that merges

Put surfaces in a `PrismGroup` and they flow into one shape as they get close.

<p align="center">
  <img src="https://raw.githubusercontent.com/rehmatsg/liquid_prism/v2.6.0/assets/readme/hero-morph.jpg" alt="Pairs of glass icon buttons merging into one shape as they move together" />
</p>

```dart
PrismGroup(
  spacing: 40,
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [heartButton, const SizedBox(width: 12), starButton],
  ),
)
```

---

## Controls

Every control supports keyboard, VoiceOver, right-to-left and Reduce Motion. A null callback disables it.

### Button

```dart
PrismButton(label: 'Save', onPressed: save)
```

`PrismButton.icon` draws an icon-only button, and `variant: PrismButtonVariant.prominent` a tinted one for the main action. For a delete action, pass `role: PrismButtonRole.destructive`.

### Switch

[Watch switch demo](https://github.com/user-attachments/assets/4d27dccd-d875-4a39-8d74-2d46549e2d39)

```dart
PrismSwitch(
  label: 'Notifications',
  value: notifications,
  onChanged: (next) => setState(() => notifications = next),
  style: const PrismSwitchStyle(activeColor: Color(0xFF0088FF)),
)
```

### Slider

[Watch slider demo](https://github.com/user-attachments/assets/1e4272e9-2e71-4204-8f53-92a15b83a5cc)

```dart
PrismSlider(
  label: 'Volume',
  value: volume,
  max: 100,
  onChanged: (next) => setState(() => volume = next),
)
```

### Tab bar

Compact by default. Use `PrismTabBarSizing.fill` for full width.

[Watch tab bar demo](https://github.com/user-attachments/assets/a239edc1-e717-4e12-914d-5ceb9ab0d1fa)

```dart
PrismTabBar(
  selectedIndex: selectedTab,
  onSelected: (next) => setState(() => selectedTab = next),
  tabs: const [
    PrismTab(label: 'Explore', icon: Icon(Icons.explore)),
    PrismTab(label: 'Studio', icon: Icon(Icons.tune)),
    PrismTab(label: 'Library', icon: Icon(Icons.grid_view)),
  ],
)
```

---

## App chrome

`PrismScaffold` floats your title, toolbar and tab bar over scrolling content.

### Glass titles

A title capsule with an avatar, like Messages.

<p align="center">
  <img src="https://raw.githubusercontent.com/rehmatsg/liquid_prism/v2.6.0/assets/readme/iphone-chat-title.png" width="440" alt="A chat on iPhone with a glass title capsule under a contact avatar" />
</p>

```dart
PrismScaffold(
  title: PrismTitle(
    avatar: const CircleAvatar(foregroundImage: AssetImage('assets/leo.jpg')),
    onPressed: openContact,
    child: const Text('Leo Brandt'),
  ),
  body: conversation,
)
```

### Scroll edge blur

Content softens and fades as it passes under a bar. You get it for free.

<p align="center">
  <img src="https://raw.githubusercontent.com/rehmatsg/liquid_prism/v2.6.0/assets/readme/iphone-edge-blur.png" width="340" alt="Chat messages blurring and fading as they scroll under the glass title" />
</p>

```dart
PrismScaffold(
  title: const Text('Maya'),
  bottomBar: composer,
  body: ListView(children: messages),
)
```

### Pull to refresh

Add `onRefresh` and the indicator drops out of the Dynamic Island.

<p align="center">
  <img src="https://raw.githubusercontent.com/rehmatsg/liquid_prism/v2.6.0/assets/readme/iphone-island-refresh.png" width="440" alt="A pull to refresh drop coming out of the Dynamic Island" />
</p>

```dart
PrismScaffold(
  title: const Text('Inbox'),
  largeTitle: const Text('Inbox'),
  onRefresh: reload,
  slivers: [
    SliverList.builder(itemCount: mail.length, itemBuilder: buildRow),
  ],
)
```

### Glass toasts

Show a message from anywhere inside a `PrismScaffold`. Toasts stay clear of the keyboard and tab bar. Tap Undo in the middle of a list and the confirmation takes its place.

| [Watch Undo and Retry · 9 seconds](https://github.com/user-attachments/assets/ca3d50e6-8a3a-4220-96af-b21ff9bdfd32) | Dark appearance |
| :---: | :---: |
| https://github.com/user-attachments/assets/ca3d50e6-8a3a-4220-96af-b21ff9bdfd32 | <img src="https://github.com/user-attachments/assets/bd3730a4-5441-44f1-ac26-122b960ebbd3" width="420" alt="Four glass toasts over a mountain lake with Undo on the second toast and Retry on the fourth" /> |

```dart
final toasts = PrismToastController.of(context);
toasts.show(
  PrismToastPreset.archived(
    'Photo archived',
    actionLabel: 'Undo',
    onAction: () {
      restorePhoto();
      toasts.show(
        const PrismToast('Restored to Library', kind: PrismToastKind.success),
      );
    },
  ),
);
```

Choose a list, expandable stack or queue. Use `showTask` for async work and `PrismToast.custom` for your own layout and controls. [Explore toasts and examples](doc/components/toasts.md).

### iPhone Duo and large screens

The same scaffold moves its controls into a side rail on a folded iPhone Duo and into a sidebar on wide windows. No extra code.

<p align="center">
  <img src="https://raw.githubusercontent.com/rehmatsg/liquid_prism/v2.6.0/assets/readme/duo-chat.png" width="440" alt="The same chat on a folded iPhone Duo, with its controls in the side rail" />
</p>

### Native iOS menus

Menus are real `UIMenu`s on iOS 17.4 and later, with a Material popup menu elsewhere.

```dart
PrismButton.menu(
  label: 'More',
  icon: const Icon(Icons.more_horiz),
  menu: const PrismMenu(
    children: [
      PrismMenuAction<String>(
        title: 'Favorite',
        value: 'favorite',
        icon: PrismMenuSfSymbol('heart'),
      ),
      PrismMenuAction<String>(
        title: 'Delete',
        value: 'delete',
        destructive: true,
        icon: PrismMenuSfSymbol('trash'),
      ),
    ],
  ),
  onSelected: handleChoice,
)
```

---

## Everything in the box

| Need | Widget |
| --- | --- |
| Glass surface, merging group | `PrismSurface`, `PrismGroup` |
| Buttons | `PrismButton`, `PrismButton.icon`, `PrismButton.menu`, `PrismButton.toggle` |
| Switch, slider, segmented picker | `PrismSwitch`, `PrismSlider`, `PrismSegmentedControl<T>` |
| Tab bar | `PrismTabBar`, `PrismTab` |
| App layout and pull to refresh | `PrismScaffold`, `PrismSliverAppBar` |
| Toolbars and back button | `PrismToolbar`, `PrismToolbarItem`, `PrismBackButton` |
| Titles | `PrismTitle` |
| Search | `PrismSearchField` |
| Forms | `PrismFormSection`, `PrismFormRow`, `PrismTextField` |
| Colour picker, tooltip | `PrismColorWell`, `PrismTooltip` |
| Tips and tours | `PrismTipAnchor`, `PrismTipCard`, `PrismTipSequence` |
| [Toasts, progress and Undo](doc/components/toasts.md) | `PrismToast`, `PrismToastController`, `PrismToastHost` |
| Scroll edge blur and fade | `PrismScrollEdge` |
| Appear and disappear transitions | `PrismVisibility` |
| Native iOS menus | `PrismMenu`, `PrismMenuRegion` |

---

## Theming

Set a theme once. Any widget can still override it with its own `style`.

```dart
PrismTheme(
  data: const PrismThemeData(
    tint: Color(0xFF6155F5),
    button: PrismButtonStyle(minimumSize: Size(88, 48)),
    slider: PrismSliderStyle(trackHeight: 8),
  ),
  child: myApp,
)
```

Your app's font is picked up automatically, and `PrismColors.of(context)` gives you the light and dark system palette. Low-level pieces for building your own controls live in `package:liquid_prism/primitives.dart`.

---

## Private iOS API

On iOS the plugin reads up to three values that UIKit does not make public, looking them up by name at run time:

- the device's Liquid Glass setting, so glass follows the user's choice;
- the Dynamic Island or notch rectangle, so pull to refresh can drop out of it;
- the display corner radius on iOS versions before iOS 26 (iOS 26 and later use public `UIView.effectiveRadius(corner:)`).

When a lookup finds nothing, glass uses your theme's `glassTint` (or the system default, 0.5), the refresh indicator works from the public safe-area insets, and page transitions use `PrismPageTransitionStyle.fallbackCornerRadius` (or square corners). Setting `glassTint` stops glass from depending on the device setting, but the plugin still performs the lookups. To build the plugin without them, set `LIQUID_PRISM_DISABLE_PRIVATE_IOS_APIS` as described in [turning them off](doc/platform_integration.md#turning-them-off). App Store review is the responsibility of the app that ships the plugin. [Platform integration](doc/platform_integration.md) has the details.

---

## Documentation

- [Component guide](doc/components.md)
- [Theming & styles](doc/customization.md)
- [Style reference](doc/style_reference.md)
- [Motion & lenses](doc/motion_and_lenses.md)
- [Native iOS menus](doc/native_menus.md)
- [Accessibility & localization](doc/accessibility.md)
- [Troubleshooting & verification](doc/troubleshooting.md)
- [Testing apps that use Liquid Prism](doc/testing.md)
- [Rendering & performance](doc/rendering.md)
- [Platform integration](doc/platform_integration.md)
- [2.0 migration guide](doc/migration-2.0.md)
- [1.0 migration guide](doc/migration-1.0.md)
- [Agent skill for apps using Liquid Prism](doc/agent_integration.md)

## Try the showcase

From a clone of the repository:

```sh
cd example
flutter pub get
../tool/run_example.sh <device-id>
```

For contributors, see [CONTRIBUTING.md](CONTRIBUTING.md), [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md), and [SECURITY.md](SECURITY.md).

## Credits & license

BSD-3-Clause, with the merged Liquid Menu UIKit bridge under MIT. Built with research from [Liquid Glass Easy](https://github.com/AhmeedGamil/liquid_glass_easy) and [GPUI Glass Demo](https://github.com/luciascarlet/gpui-glass-demo). See [LICENSE](LICENSE), [LICENSE-liquid-menu](LICENSE-liquid-menu), and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).
