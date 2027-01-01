---
name: liquid-prism
description: Use when a Flutter app builds, styles, themes, upgrades or debugs Liquid Prism (`package:liquid_prism`, `Prism*` widgets), including glass surfaces, buttons and controls, PrismScaffold bars, tab bars and toolbars, native iOS menus, scroll edges, and glass that renders flat, offset or opaque.
---

# Liquid Prism in a Flutter app

Liquid Prism draws iOS Liquid Glass in Flutter with Impeller shaders: glass
surfaces, controls, adaptive app chrome (`PrismScaffold`) and real UIKit popup
menus through its iOS plugin. This skill is for apps that depend on the
package, not for changing the package itself.

## 1. Read the installed package before writing code

This skill can be newer or older than the app's dependency. When they
disagree, the installed sources win.

1. `grep -A9 '^  liquid_prism:' pubspec.lock` gives the source (`git`,
   `hosted` or `path`), the `version` and, for git, the `resolved-ref`.
2. `grep -A2 '"name": "liquid_prism"' .dart_tool/package_config.json` gives
   `rootUri`, the package root (a relative URI is relative to `.dart_tool/`).
   Run `flutter pub get` first if the file is missing; in a pub workspace it
   sits at the workspace root.
3. In that root: `pubspec.yaml` has the version; `lib/liquid_prism.dart` and
   `lib/primitives.dart` list every public type; `CHANGELOG.md` says what each
   version changed; `doc/` holds the component, customization, menu and
   rendering guides and `doc/style_reference.md` (every style field and its
   default); `example/lib/main.dart` is a compact working app.

Check every constructor and parameter you use against that root's `lib/`
before writing it. Read the pub cache, never edit it, and never import
`package:liquid_prism/src/...`.

To upgrade, read the `CHANGELOG.md` sections between the old and new version;
entries marked **Behaviour change** or **Visible change** may need app edits.
From `1.x`, run `dart fix --apply`, then follow `doc/migration-2.0.md` in the
package root; from `0.x`, start with `doc/migration-1.0.md`.

## 2. Rules that prevent most mistakes

- Call `await Prism.initialize()` after `WidgetsFlutterBinding.ensureInitialized()`
  and before `runApp`, so shaders are ready for the first frame.
- Leave defaults alone unless asked. They are measured against iOS; copying
  native numbers into app code only freezes them.
- Widgets take behaviour (values, callbacks, labels); looks go in immutable
  `Prism*Style` objects. A local `style` beats `PrismThemeData`, which beats
  the native default. Put app-wide looks in one `PrismTheme`.
- Values are parent-owned: rebuild with the accepted value in the callback. A
  null callback disables the control on every input path.
- Every `PrismButton` and `PrismToolbarItem` needs `label`, even icon-only
  ones; it is the accessible name.
- Do not wrap Prism controls, toolbar items, tab bars or menu triggers in
  `GestureDetector`, `InkWell` or another button. Each owns its gestures; use
  its own `onLongPress`, `onLongPressed` or a `PrismMenuRegion`.
- Glass must sit over content painted in the same scene, and no `Opacity`,
  `FadeTransition`, `ShaderMask`, `ColorFiltered`, `ImageFiltered`,
  `BackdropFilter`, saveLayer clip or `Transform(filterQuality:)` may sit
  above it. Fade glass with `PrismVisibility`.
- Popups on iOS are native `UIMenu`s. Build them with `PrismButton.menu`,
  `PrismToolbarItem.menu` or `PrismMenuRegion`, never as Flutter overlays.
- The package has no sheets, wheel pickers or date pickers. Use the app's
  Cupertino or Material ones; do not build glass copies.
- Tab bars are compact by default; full width is opt-in (`PrismTabBarSizing.fill`).
- Ordinary pages use `PrismScaffold(slivers: ...)`. The scaffold pads content
  for its bars; do not add `SafeArea` or bar-height padding on top.
- Glass is for the controls layer. Inside content (cards, forms, lists) use the
  `bordered`, `borderless` or `plain` button variants and `PrismFormSection`.
  Buttons inside a glass surface use the `inset` variant.

## 3. Load the reference for the task

| Task | Read |
| --- | --- |
| Install, initialize, imports, `PrismTheme`, colours, the device glass setting, frosted rendering, haptics | [setup-and-theming.md](references/setup-and-theming.md) |
| `PrismSurface`, glass materials, shapes, `PrismGroup`, enter and exit transitions | [surfaces.md](references/surfaces.md) |
| Buttons, switch, slider, segmented control, search, text fields, forms, colour well, tooltip, badges, standalone tab bar | [controls.md](references/controls.md) |
| `PrismScaffold`, titles, toolbars, back button, tab bar placement, sidebar, pull to refresh, scroll edges, insets, `PrismSliverAppBar` | [bars-and-scaffolds.md](references/bars-and-scaffolds.md) |
| Native menus, primary actions, title menus, back history, the fallback menu | [menus.md](references/menus.md) |
| VoiceOver, Reduce Transparency, Increase Contrast, Reduce Motion, Dynamic Type, `PrismLocalizations` | [accessibility-and-localization.md](references/accessibility-and-localization.md) |
| Glass looks wrong, layout or insets are off, and how to check work | [troubleshooting-and-verification.md](references/troubleshooting-and-verification.md) |

## 4. Check the work

Run `flutter analyze` and the app's tests. Widget tests render the frosted
fallback, so they prove layout, semantics and callbacks but not glass. For
anything visual, run the app on an iOS device or simulator (Impeller) and look.
Report which checks ran and what was not seen on a real renderer.
