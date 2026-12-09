# Troubleshooting and verification

Diagnose from the widget tree and resolved settings before blaming the
renderer. Reproduce with the default style first, then add the app's overrides
one at a time. Read debug console output: Prism reports the two most common
composition faults itself.

## Symptoms

| Symptom | Likely cause | Fix |
| --- | --- | --- |
| Glass looks like a plain frosted blur, no refraction or rim | The renderer lacks shader filters (`Prism.isShaderSupported` is false: widget tests, Skia, some Android setups); `renderMode: PrismRenderMode.frosted` in a theme; `Prism.initialize()` not awaited | Run on Impeller; check the theme; await `Prism.initialize()` before `runApp` |
| Glass barely visible | Glass over a flat colour, or the device Liquid Glass setting at its clearest | Expected. Put real content behind it, or pin `glassTint` if the design requires |
| Glass is opaque white or grey | Reduce Transparency on (device or `reduceTransparency: true`), or Increase Contrast | Expected native behaviour; check the settings before changing code |
| Glass turns into a flat tinted shape with no blur or refraction, often only during a fade; console says "an ancestor ... isolates the backdrop of this glass" | `Opacity` or `FadeTransition` below 1, `ShaderMask`, `ColorFiltered`, `ImageFiltered`, `BackdropFilter` or a `Clip.antiAliasWithSaveLayer` clip above the glass. Also `showDialog` fades and Material fade or zoom page transitions while they run | Move the effect off the glass's ancestors; fade glass with `PrismVisibility`; prefer Cupertino page transitions for glass pages |
| Glass on the page behind a sheet, or under a scaled transform, turns into flat tinted shapes; console says "an ancestor moves this glass after rasterization" | A `Transform` with `filterQuality`, or another `ImageFilter.matrix` layer, such as the covered-page scale of `CupertinoSheetRoute` | Use a plain `Transform` without `filterQuality`; to keep glass on a page behind a sheet, use a route whose covered-page scale is a plain transform |
| Toolbar drawn twice, or missing, during a custom page transition | The page is animated as a captured image (`SnapshotWidget`, `toImage`) while the scaffold's route flight hides its toolbar and draws a travelling copy | Wrap those pages in `HeroMode(enabled: false)`; their toolbars then slide with the page |
| Toolbars slide with the page in a nested (per-tab) navigator | That navigator has no `HeroController`, so no route flight runs | Add `HeroController()` to its `observers`, or wrap it in `HeroControllerScope` |
| Content hidden under the bar, or a gap twice the bar's height | Insets applied twice or not at all | `slivers` pads for you; a `body` with explicit `padding` adds `MediaQuery.paddingOf(context)` from inside the body; remove extra `SafeArea` |
| Large title never collapses, edge effect never shows, pull to refresh dead | The scaffold follows the wrong scrollable | Set `scrollDepth` to the real nesting depth; a short `body` list needs `AlwaysScrollableScrollPhysics` |
| Two refresh spinners | `RefreshIndicator` or `CupertinoSliverRefreshControl` inside a scaffold with `onRefresh` | Remove the extra indicator |
| Taps, drags or scrolling fight over a control | A `GestureDetector`, `InkWell` or button around a Prism control or menu trigger | Remove it; use the control's own callbacks or `PrismMenuRegion` |
| A Material menu on iPhone | iOS below 17.4, or the plugin is missing from the native build | Check `await prismMenus.supportsNativeMenu`; do a full rebuild after adding or upgrading the package |
| Toolbar icons or glass button labels black where the accent was expected | Regular glass uses the label colour, as on iOS | Set `foregroundColor` in `PrismToolbarStyle`, `PrismButtonStyle` or on the item |
| Previous page visible through the page, or page not see-through over a wallpaper | `backgroundColor` | The scaffold is opaque by default; a fully transparent colour paints nothing |
| Status bar style keeps resetting | The outermost scaffold sets it | `PrismScaffoldStyle(setsSystemOverlayStyle: false)` or `systemOverlayStyle:` |
| A style or theme value seems ignored | Resolution order, or a widget `variant`/`size` argument beating the style; `copyWith(null)` keeping an override; `PrismTheme(inherit: false)` | Read the resolution rules in the setup reference; check every theme between the widget and the root |
| Tab icon missing or flickering inside the moving pill | `RepaintBoundary` (or a widget that adds one) in a custom tab icon; stateful icons briefly have two instances | Keep tab icons plain and stateless |
| Chrome in the wrong place in a scaled preview or embedded phone frame | The nested scaffold inherits the host window's rail and safe area | Give the preview its own `MediaQuery` and a `PrismSystemChromeScope` |
| Tooltip bubble misplaced | A `CompositedTransformFollower` between tooltip and overlay | Restructure, or set `useRootOverlay: true` |
| Dropped frames over moving content on low-end Android | The optical pass costs too much there | Profile; consider `renderMode: PrismRenderMode.frosted` for that subtree, and fewer, smaller glass areas |

## Verifying a change

1. **Static.** Run `flutter analyze`. Check that no file imports
   `package:liquid_prism/src/`, every button and toolbar item has a real
   `label`, and no Prism control sits inside another gesture owner.
2. **Widget tests.** Tests render the frosted fallback and open the Material
   fallback menu. Use them for layout, insets, semantics and callbacks:
   `find.bySemanticsLabel('Save')` finds a Prism button by its label, and a
   `Builder` inside a scaffold body can read the published
   `MediaQuery.paddingOf`. Do not use goldens to judge glass: they cannot show
   refraction.
3. **On a real renderer.** Run on an iOS device or simulator
   (`flutter run -d <device-id>`) for anything visual. After adding or
   upgrading the package, stop and rebuild; hot restart does not pick up new
   shaders or native plugin code. Check, as the change warrants:
   - light and dark appearance, with real content behind the glass;
   - the page at the top, mid-scroll, collapsed and scrolling back;
   - the keyboard up, rotation, and the iPhone Duo or a large window if the app
     supports them;
   - Reduce Transparency, Increase Contrast, Reduce Motion, larger text and
     right-to-left where the change touches them;
   - native menus on iOS 17.4+ and the fallback on Android.
4. **Performance.** Judge cost in profile mode on the slowest target phone,
   not on the simulator. On iOS, an app that does not need Display P3 can set
   `FLTEnableWideGamut` to false in `Info.plist` to halve the bandwidth of every
   glass capture.

Report which checks ran, on which device and OS, and what remains unseen on a
real renderer. Do not claim glass looks right from tests or analysis alone.
