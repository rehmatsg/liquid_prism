# Troubleshooting & verification

When diagnosing a rendering, layout, or gesture issue, start with default styles on a real renderer and add overrides back one at a time. Watch the debug console: Liquid Prism logs warnings for backdrop isolation and post-rasterization transforms.

## Common symptoms

| Symptom | Likely cause | Fix |
| --- | --- | --- |
| Glass renders as a plain frosted blur with no refraction or rim | `Prism.isShaderSupported` is false (widget tests, Skia, or non-Impeller Android), `renderMode: PrismRenderMode.frosted` is set in `PrismThemeData`, or `Prism.initialize()` was not awaited | Run under Impeller, inspect `PrismThemeData.renderMode`, and `await Prism.initialize()` before `runApp` |
| Glass is barely visible | Placed over a flat solid color, or the iOS Liquid Glass setting is at its clearest | Place glass over rich content, or pin `PrismThemeData(glassTint: ...)` |
| Glass looks opaque white or dark grey | Reduce Transparency (device setting or `reduceTransparency: true`) or Increase Contrast is enabled | Expected native behavior; see [Accessibility & localization](accessibility.md) |
| Glass turns into a flat tinted shape during a fade or under an effect (console warns about backdrop isolation) | An ancestor `Opacity`/`FadeTransition` below 1.0, `ShaderMask`, `ColorFiltered`, `ImageFiltered`, `BackdropFilter`, or `Clip.antiAliasWithSaveLayer` isolates the backdrop | Move the effect off ancestors of glass, fade glass with `PrismVisibility`, and prefer Cupertino page transitions for glass pages |
| Glass on a covered page behind a sheet turns flat (console warns about transform after rasterization) | An ancestor `Transform` with `filterQuality` (or `ImageFilter.matrix`), such as `CupertinoSheetRoute`'s background scale | Use a plain `Transform` without `filterQuality`, and wrap the page in `PrismTransitionSnapshot` while animating if you want a still raster without displacing glass |
| Toolbar appears twice or disappears during a custom page transition | The page is animated as a captured image (`PrismTransitionSnapshot` / `SnapshotWidget` / `toImage`) while `PrismScaffold`'s toolbar flight moves the bar | Wrap that page in `HeroMode(enabled: false)` so its toolbar slides with the page |
| Toolbars slide with the page inside a nested (per-tab) navigator | That nested navigator has no `HeroController` | Add `HeroController()` to its `observers` or wrap it in `HeroControllerScope` |
| Content is hidden under a bar, or padded twice | Insets applied twice or missing | `PrismScaffold.slivers` applies insets automatically; a `body` scrollable with explicit `padding` should add `MediaQuery.paddingOf(context)` from inside the body and avoid extra `SafeArea` wrappers |
| Large title never collapses, edge effects stay off, or pull-to-refresh never triggers | `PrismScaffold` is listening to a nested scrollable at the wrong depth, or a short list cannot overscroll | Set `scrollDepth` to match the nesting depth; give short `body` scrollables `AlwaysScrollableScrollPhysics` |
| Two refresh indicators appear | A `RefreshIndicator` or `CupertinoSliverRefreshControl` is nested inside a `PrismScaffold(onRefresh: ...)` | Remove the duplicate refresh indicator |
| Taps, drags, or scroll gestures conflict on a control | Another `GestureDetector`, `InkWell`, or button wraps a Prism control or menu trigger | Remove the outer gesture owner and use the control's callbacks or `PrismMenuRegion` |
| Material popup menu appears on iPhone instead of native `UIMenu` | Device is below iOS 17.4, or native plugin binaries are stale | Check `await prismMenus.supportsNativeMenu` and run a clean native rebuild (`flutter clean`) after installing or upgrading |
| Toolbar icons or regular glass button labels are black/white instead of accent-colored | Regular glass controls default to the native label color on iOS | Override `foregroundColor` in `PrismToolbarStyle`, `PrismButtonStyle`, or per item |
| Previous route shows through a page, or wallpaper behind a scaffold is hidden | `PrismScaffold` paints opaque `PrismColors.systemBackground` by default | Pass `backgroundColor: const Color(0x00000000)` on wallpaper/transparent pages |
| Status bar style keeps reverting | The outermost `PrismScaffold` manages the status bar style automatically | Set `PrismScaffoldStyle(systemOverlayStyle: ...)` or `setsSystemOverlayStyle: false` |
| A theme or style override seems ignored | Precedence order (`local style` > `PrismThemeData` > native), a widget `variant`/`size` argument, or `PrismTheme(inherit: false)` | See [Theming & customization](customization.md) for exact merge precedence |
| Tab icon flickers or disappears inside the moving glass pill | A `RepaintBoundary` or stateful widget inside a tab icon | Keep tab icons plain and stateless |
| Chrome places a rail or safe area incorrectly inside an embedded device preview | The preview inherits the host window's `PrismSystemChrome` and `MediaQuery` | Wrap the preview in its own `MediaQuery` and `PrismSystemChromeScope` |
| Tooltip bubble is offset from its target | A `CompositedTransformFollower` sits between the tooltip and its overlay | Restructure the subtree or pass `useRootOverlay: true` |
| Dropped frames over animated content on low-end Android devices | Full optical refraction pass is heavy on entry-level GPUs | Profile in release/profile mode; reduce overlapping glass area or set `PrismThemeData(renderMode: PrismRenderMode.frosted)` on that subtree |

## Verification checklist

1. **Static analysis:** Run `flutter analyze` and confirm your app imports only public libraries (`package:liquid_prism/liquid_prism.dart`, `primitives.dart`, or `testing.dart` in tests), never `package:liquid_prism/src/`.
2. **Widget tests:** Headless tests render the frosted fallback and Flutter fallback menus, making them ideal for verifying layout, insets, semantics, focus, and callbacks. Use `package:liquid_prism/testing.dart` (`PrismTesting.reset`, `PrismFakeMenuPlatform`, `PrismFakeColorPicker`) as described in the [testing guide](testing.md). Do not rely on headless golden tests to verify optical refraction.
3. **Real renderer check:** Verify visual, shader, and native menu changes on an iOS simulator/device or Impeller-enabled Android device (`flutter run`). After upgrading Liquid Prism, perform a full rebuild rather than hot restart so updated shaders and Swift plugin code are bundled. Check:
   - Light and dark appearances over rich scrolling content.
   - Scroll positions at top, mid-scroll, collapsed, and returning to top.
   - Keyboard open/close, rotation, and split/Duo layouts if supported.
   - Reduce Transparency, Increase Contrast, Reduce Motion, large text, and RTL.
   - Native menus on iOS 17.4+ and fallback menus on Android.
4. **Performance profiling:** Measure frame times in profile mode on real target hardware. See [Rendering & performance](rendering.md) for glass grouping and GPU bandwidth tips (including `FLTEnableWideGamut` on iOS when Display P3 is not needed).
