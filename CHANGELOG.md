# Changelog

## Unreleased

- Add the `LIQUID_PRISM_DISABLE_PRIVATE_IOS_APIS` environment variable, which builds the iOS plugin without its two private UIKit lookups (the device Liquid Glass setting and the Dynamic Island or notch rectangle). Set it in your Podfile with CocoaPods, or in the build's environment with Swift Package Manager; glass then uses your theme's `glassTint` or 0.5, and pull to refresh estimates the housing from the safe area. Without it the plugin behaves as before. See [turning them off](doc/platform_integration.md#turning-them-off).

- Add `PrismMenuImage.pixelRatio`, the bitmap's pixels per point (finite and at least 1, default 1), so a bitmap drawn for a 2x or 3x screen shows at its point size in native and fallback menus instead of two or three times larger.

- Fix the iOS plugin never cleaning up when its Flutter engine is destroyed, as in add-to-app or with several engines. It now removes its menu overlay view, method and event handlers and observers, closes an open menu or colour picker, returns the Flutter view to standard dynamic range, and stops a menu that is still loading deferred items from waiting. Each engine has its own menu overlay, so menus and colour pickers open in that engine's window.

- Fix a native menu's light or dark appearance staying on the overlay that anchors later menus and colour pickers after the menu closes.

- Fix `PrismColorWell` treating the picker as shown when iOS refuses to present it; the well now runs `onFallback`.

- Deprecate the Swift `MenuOverlayHost.shared`. Each `LiquidPrismPlugin` owns its own host; create one with `MenuOverlayHost()`.

- The package asks the iOS plugin for the platform version on the `liquid_prism/system` channel instead of `liquid_prism/menus`. Tests that mocked `getPlatformVersion` on `liquid_prism/menus` to set `PrismPlatform.iosVersion` must mock it on `liquid_prism/system`, or call `PrismTesting.setIOSVersion`.

## 2.0.0

Upgrading from 1.x: raise the constraint to `^2.0.0`, run `dart fix --apply`, then follow the [2.0 migration guide](https://github.com/rehmatsg/liquid_prism/blob/main/doc/migration-2.0.md).

- **Behaviour change:** when the shaders fail to load, `Prism.initialize()` completes and glass draws its frosted fallback, with the error reported once through `FlutterError.onError`, instead of throwing.

- Fix glass keeping a popped page's layers alive, merged glass rebuilding its outline every frame, and concentric shapes keeping stale corners after their container's shape changes.

- **Breaking:** `PrismOptics.cornerRadius` is removed; `PrismShape` owns the contour. Pass `shape: PrismShape.rect(cornerRadius: ...)` next to the optics. A surface given optics without a shape keeps its 32-point rounded rectangle.

- **Breaking:** `PrismToolbarItem.width` is `extent`, since it is the item's length along the bar and its height on a vertical rail, and `PrismColorWell.fallback` is `onFallback`, like the well's other callbacks. `dart fix --apply` rewrites both.

- **Breaking:** `PrismMotion` takes `PrismSpring`s like `PrismControlMotion`: `travel`, `press` and `release` replace `response`/`bounce`, `pressResponse`/`pressBounce` and `releaseResponse`/`releaseBounce`. Every field is nullable and null means the inherited or native motion. It gains `merge`, and the `spring`, `pressSpring` and `releaseSpring` getters are removed. `dart fix --apply` rewrites the constructor pairs. **Behaviour change:** a `PrismMotion` on a button, toolbar or tab bar style merges over the theme's `motion` field by field instead of replacing it, and a field set to its 1.3.0 default value counts as an override: `PrismMotion(pressScale: 1.1126)` holds glass buttons at that scale instead of the size-adaptive native growth.

- `PrismScaffold` bar item flights include toolbar items, Back buttons and Close buttons whose glyph is an app's own widget, such as an icon widget that paints an SVG and reads `IconTheme`. Before, one such item stopped the whole bar from flying. An `Icon` stays in place when its `IconData` matches. A custom glyph stays in place when its type and key match, or, without a key, when its type matches on the same item (its key, else its label). Key custom glyphs by what they show, so a glyph that changes on one item swaps instead of switching halfway through the flight. **Behaviour change:** `PrismBackButton(close: true)` without an explicit icon flies with the leading capsule instead of sliding with its page.

- Fix HDR glass staying on after it is turned off at runtime on iOS: the Flutter view now returns to standard dynamic range.

- Fix a native iOS menu that never appeared after replacing an open menu still being reported as presented.

- Menus document that they carry no result type by design: `onSelected` callbacks receive `Object?`, and `prismMenus.show<T>` casts the selected value to `T`.

- Add `PrismScaffold.tabBarBuilder`, which wraps the scaffold's tab bar in your own widget while `tabBar` stays the `PrismTabBar` the sidebar, search and accessory read. In debug builds, `tabBarPlacement: PrismTabBarPlacement.sidebar` with a `tabBar` that is not a `PrismTabBar` now asserts instead of silently showing no sidebar.

- **Breaking:** building for iOS needs Xcode 16 or later. The iOS plugin compiles in the Swift 6 language mode through both Swift Package Manager and CocoaPods, and `LiquidPrismPlugin` is main-actor isolated: Swift code that calls `LiquidPrismPlugin.register(with:)` directly must call it from the main actor, as an app delegate already does.

- **Breaking:** `PrismButton`'s deprecated `destructive` parameter and getter are removed; use `role: PrismButtonRole.destructive`. `dart fix --apply` rewrites a literal `destructive: true` or `false`.

- **Breaking:** `PrismLensStyle.chromaticAberration` and `chromaticBand`, which had no effect, are removed; use `dispersion`. `dart fix --apply` removes them.

- **Breaking:** `PrismScrollEdge.fade` takes its look from `style`: `extent`, `endExtent`, `sigma`, `fadeOpacity`, `plateau` and `color` move into `PrismScrollEdgeStyle` (`color` becomes `fadeColor`), which gains `extent`, `endExtent` and `plateau`. **Behaviour change:** a fade now also takes `sigma`, `fadeOpacity` and `fadeColor` from the theme's `scrollEdge` when its own style leaves them null; set them on the fade's `style` to keep the 1.x look.

- **Breaking:** the menu callback on `PrismButton` and `PrismToolbarItem` is read as `onSelected`, the name the constructors already take; `dart fix --apply` renames reads of `onMenuSelected`.

- Add `PrismBackButton.onSelected`, which receives the value of the action chosen from a custom `menu`.

- **Breaking:** `PrismPlatform.supportsShaders` and `PrismEdgeBlur.preload()` are removed; use `Prism.isShaderSupported` and `Prism.initialize()`. `dart fix --apply` rewrites both.

- **Breaking:** resolution helpers are no longer public API: `PrismTitle.resolve` is removed; `PrismTitle.extentOf`, the `PrismTitleStyle.resolved*` getters, `PrismScrollEdgeStyle.resolve` and its default and hairline constants, and `PrismNavigationBarStyle.titleSpring` and `titleHideSpring` are internal. Leave style fields null for the native values, or set `revealSpring` and `hideSpring`.

- **Breaking:** `PrismTitleStyle.padding` is an `EdgeInsetsGeometry?`, so `EdgeInsetsDirectional` padding follows the reading direction.

- `PrismButton`, `PrismButton.menu` and `PrismButton.toggle` no longer need a `label` beside a `child`: a `child` with a `semanticLabel` names the button. **Breaking** only for code that reads `label` as a non-null `String`.

- `PrismThemeData.merge` accepts null, as every style's `merge` does.

- Add `lib/fix_data.yaml`, so `dart fix --apply` migrates the 2.0 renames and removals, and [a 2.0 migration guide](doc/migration-2.0.md).

- The README states what each platform gets and discloses that the iOS plugin reads two private UIKit values: the device Liquid Glass setting and the Dynamic Island or notch rectangle. See [platform integration](doc/platform_integration.md) for the fallbacks and App Store notes.

- Android is declared as a supported platform, so pub.dev lists it. The package runs there on its Dart fallbacks, with no native Android code.

- The published package is about half the size: it leaves out maintainer docs, Swift tests and README images, and its example is the single-file `example/lib/main.dart`.

- The showcase app starts from `example/lib/showcase_main.dart`, and `example/lib/main.dart` is the self-contained API example. `tool/run_example.sh` still launches the showcase.

- `PrismRefreshController` tells its listeners when a refresh ends because its scaffold was removed or switched to another controller, and no longer throws when it is disposed while a refresh is running.

- Setting `historyTitle` on a `PrismScaffold` or `PrismSliverAppBar` back to null removes the page's name from the back button history.

- `PrismStretch.driven` applies the `drag` and `pressed` it is created with.

- `PrismSegmentedControl` with `PrismSegmentedSizing.fitLabels` measures `Icon` segments.

- `PrismSwitch` and `PrismSlider` no longer play iOS haptics in a web app on iPhone.

- `PrismTooltip(enabled: false)` is no longer announced to assistive technology.

- **Behaviour change:** `PrismColorWell` is disabled off iOS when it has no `fallback`, has a hit area of at least 44 points around its 28 point swatch (so it takes at least 44 by 44 points of layout), and is announced as "Color" when it has no `title` or `label`. **Breaking:** `PrismLocalizations.colorWellLabel` is abstract; a direct implementation of `PrismLocalizations` must add it.

- Add `package:liquid_prism/testing.dart` for app tests. `PrismTesting.reset()` restores Prism's global state, `PrismTesting.ensureInitialized()` keeps leak tracking quiet, `PrismFakeMenuPlatform` and `PrismFakeColorPicker` record menus and pickers and act for the user, and `PrismTesting.setSystemChrome` and `PrismTesting.setIOSVersion` report device chrome on any host. Tests no longer need `lib/src` imports or channel names. See the [testing guide](doc/testing.md).

- **Breaking:** remove `toMap`/`fromMap` from `PrismMenu`, `PrismMenuElement` and its subclasses, `PrismMenuIcon`, `PrismMenuAnchor`, `PrismMenuEvent` and `PrismSystemChromeData`. The channel format is internal.

- **Breaking:** remove `PrismMenus.debugSelect`; use `PrismTesting.selectMenuAction`.

- Add `PrismMenuIconData` and `PrismMenuSfSymbol.fallback`, so menus off iOS and before iOS 17.4 show real icons. **Breaking:** an exhaustive `switch` over `PrismMenuIcon` needs a `PrismMenuIconData` case.

- **Behaviour change:** the fallback menu no longer draws a dot for an SF Symbol without a `fallback`. It shows `PrismMenu.title` and an opened submenu's title as headers, and draws destructive submenus in the destructive colour.

- **Behaviour change:** `prismMenus.isPresented` is true while a fallback menu is open, and `prismMenus.dismiss()` closes it. Errors on the native menu event stream no longer surface as uncaught errors.

- `PrismSwitch`, `PrismSlider`, `PrismSegmentedControl`, a tappable `PrismTitle` and `PrismMenuRegion(child:)` take `focusNode`, `autofocus`, `onFocusChange` and `mouseCursor`; `PrismColorWell` adds `onFocusChange` and `mouseCursor`. Enter or Space opens a focused menu region.

- **Behaviour change:** Prism strings follow Flutter's Material localizations where they match (close, More, Show menu, Delete, Collapsed), and the "Collapsed" value follows Cupertino localizations.

- **Behaviour change:** count badges group digits the way the app's Material localizations do, and with commas without them. The announced count uses the same format.

- A loading `PrismButton` announces "In progress" as its value.

- `PrismTextField` adds `groupId`, `keyboardAppearance` and `contextMenuBuilder`; `PrismTextFormField` adds those plus `clearLabel`, `onTap`, `onTapOutside` and `onFocusChange`. Outside a form section its error text uses the theme's form error style.

- `PrismStretch.alignment` accepts directional alignments.

- Add `PrismTabBarSearch.copyWith`, `PrismSpring.copyWith(physics:)`, `PrismShape.path(textDirection:)` and `PrismPressable.semanticValue`.

- **Breaking:** `PrismLocalizationsDelegate`'s builder also receives `MaterialLocalizations?`, and `PrismDefaultLocalizations` takes `[cupertino, material]`.

- **Breaking:** apps that implement `PrismLocalizations` directly must implement `collapsedTabBarValue`, `colorWellValue`, `loadingButtonValue` and `formatBadgeCount`.

- **Breaking:** the `PrismBadge.text` getter is removed; use `PrismLocalizations.of(context).formatBadgeCount(count)`.

- Follow the native interactive back swipe in `PrismScaffold`'s bar items, as recorded by hand on an iPhone. While the finger is down, the outgoing page's glyphs and the capsules with no counterpart stay in place at full opacity and size; a capsule that also exists on the page below moves 0.48 of the swipe's progress toward its place there with its glyphs riding along, and a capsule that will join a neighbour moves toward it so the glass group merges them. A release that completes the pop runs the glyph swap, bulge and materialization from the held geometry 0.07 seconds after touch-up; a release that cancels returns the capsules with the page and changes nothing else. Under Reduce Motion the items stay pinned during the swipe and cross-fade after release. A bar morph still running when its route animation ends, after a swipe or a 0.5 second push, now finishes over the resting bar, which stays tappable, instead of being cut short. **Behaviour change:** bar items no longer follow the whole swipe.

- **Visible change on upgrade:** the toolbar route flight is new since 1.3.0, so an app upgrading from 1.3.0 gets all of it at once on every ordinary push and pop between `PrismScaffold` pages: the trailing capsules and the iPhone Duo rail stay in place and morph, the leading capsule and Back button stay at the leading edge, and bottom toolbar items stay in place, as described in the entries below. It runs between opaque `PageRoute`s of a navigator with a `HeroController`; other routes, nested navigators without a `HeroController`, dialogs and sheets are unchanged. To keep a page's toolbars sliding with the page, for example when the app animates pages as captured images during a custom transition, wrap the page in `HeroMode(enabled: false)`.

- Keep `PrismScaffold`'s bottom bar items in place across a push or pop, as iOS 27 bottom toolbars do. When the bottom bar is made of toolbar items (the `bottomLeading`, `bottom` and `bottomTrailing` placements) and `bottomBar` is empty or a `PrismToolbar` of standard items, a capsule on both pages stays put: an identical item cross-fades its glyph through 0.7 scale on springs fitted to UIKit's samples, a changed item swaps its glyph at 0.2 scale while the capsule bulges, and a bottom bar on one page only materializes or dematerializes in place. Any other `bottomBar` widget slides with its page as before.

- Match the native motion of bar items across a push or pop between `PrismScaffold` pages. A capsule that stays but changes its content now bulges about 16 points wider and 1.2 times taller, peaking 0.13 to 0.17 seconds in and settling with a small undershoot by about 0.57 seconds; a glyph that leaves shrinks to 0.2 scale about its centre and fades, and a glyph that arrives grows from 0.2 scale at its final centre, crossing about 0.12 seconds in. A capsule with no counterpart and no neighbour, such as the Back button, materializes from or dematerializes to 1.2 times its height and up to 16 points of extra width in place. The springs are fitted to UIKit's per-frame samples and run on their own clock from the start of the transition, so a longer or shorter route animation no longer stretches them. **Behaviour change:** under Reduce Motion the bar items no longer slide with their page; they stay in place and cross-fade at a fixed size, and a capsule that changes width springs to it without bulging, as measured with Reduce Motion on. A back swipe still drives the flight from the gesture as before.

- Keep the leading capsule in place across a push or pop between `PrismScaffold` pages, as the iOS 27 navigation bar does. A leading toolbar item and the Back button now share one capsule at the leading edge: the item's glyph leaves and the chevron arrives inside it, and the reverse on pop. With no leading item on the page below, the Back button materializes in place on push and dematerializes on pop instead of sliding in with its page. It applies to standard icon and text items and to a `PrismBackButton` with an `Icon` glyph; another `leading` widget slides with its page as before. **Fix:** a scaffold inside a route that is not opaque, such as `showCupertinoSheet`, no longer takes part in the toolbar flight, so the page below keeps its bar items while the sheet slides over it.

- Add `PrismScaffold.tabBarAccessory` and `PrismTabBarAccessoryPlacement`, UIKit's tab view bottom accessory on iOS 27, for content such as a mini player. The scaffold draws a 48 point glass capsule with the tab bar's glass and gives the child its bounds; the child reads `PrismTabBarAccessoryPlacement.of(context)` to switch between its `expanded` and `inline` layouts. On a bottom bar it sits 8 points above the bar at the width of the bar and its trailing circle, and the body's bottom inset grows by 56 points; while the bar is minimized it moves into the bar's row, 14 points from the minimized tab circle and from the trailing circle, and the inset returns to the bar's own. The placement and the inset change in the frame the bar starts to minimize or restore, and the capsule moves on the springs measured from UIKit, started in the same frame as the bar's morph: its width first and its drop 0.03 seconds later when minimizing, its rise first and its width 0.05 seconds later when restoring. It is drawn under the bar and never touches the circles. While `tabBarSearch` is open it stays expanded above the bar's row. On the iPhone Duo rail it is always expanded, in the content column at the row of the rail's bottom circle, with a 72 point bottom inset. With the tabs in the sidebar or a dock it sits at the bottom of the content column, a Prism choice. It hides with the bar while a software keyboard is up, and Reduce Motion switches it without the travel. Scaffolds without an accessory lay out as before.

- Fix glass turning into flat tinted shapes on every Cupertino sheet and on whole pages that fade or are filtered. The flat face added for glass that is cut off from its backdrop was applied to any glass under a layer with its own render pass, including pages that paint their own background inside that layer, where glass works. It now applies only when nothing is painted behind the glass inside the layer, or when a filtered transform moves the page after drawing it, and never to glass inside another surface's own content fade.

- Add `PrismScaffold.tabBarSearch` and `PrismTabBarSearch`, which open a search field above the keyboard from a `PrismTabRole.search` tab, as UIKit's tab view does with search tab selection activation on iOS 27. The search tab becomes the trailing circle at rest, like a prominent tab. Selecting it through `onSelected` focuses the field: on a bottom bar the selected tab collapses to the minimized bar's 48 point tab circle and the search circle grows into the field with a 48 point close button, in step with the keyboard, and the field rises with the keyboard inset to 8 points above it, as one centred group the window's width less 8 point margins and at most 548.58 points wide; on the iPhone Duo rail the rail stays, the field sits in the circle's row with the close button in the rail's column, and rises the same way. The body's bottom inset is the keyboard's height. The close button and the collapsed tab re-select the previous tab through `onSelected` and leave the query text to the app; the field shrinks back into the circle as the keyboard goes down, and the pill returns at rest. Scroll minimizing pauses while search is open, and a minimized bar's search circle opens it directly. A prominent tab keeps the circle, and the sidebar and side docks show no field. Scaffolds without `tabBarSearch` behave as before.

- Add `PrismScaffold.tabBarMinimizeBehavior` and `PrismTabBarMinimizeBehavior`, which collapse the scaffold's bottom tab bar to its selected tab on scroll as UIKit's `tabBarMinimizeBehavior` does on the iPhone, and `PrismTabBar.minimized` with `onExpand` for a bar outside a scaffold. The bar minimizes after 65 points of scroll in the chosen direction within one drag, while the finger is down, and restores when the minimized tab is tapped, when the status bar scrolls the page to the top, or when a scroll back reaches the top edge (the bottom edge for `onScrollUp`). The housing morphs into a 48 point circle showing the selected tab's selected icon in the selected colour, on the spring measured from UIKit's morph, a prominent tab's circle shrinks to 48 points, and a `PrismTabRole.search` tab moves to that trailing circle when there is no prominent tab; tapping a trailing circle selects its tab and restores the bar. The circles sit inside the resting bar at its ends, so the body's insets do not change: 28 points from the window's edges when the bar spans its row, as on the iPhone, and flush with the ends of a narrower centred bar, as on the open iPhone Duo. The minimized tab is one button with the value "Collapsed", from the new `PrismLocalizations.collapsedTabBarValue`. The rail and the sidebar never minimize. The default is `never`, and a bar with `minimized: false` lays out as before.

- Add `PrismTab.role` and `PrismTabRole`. A tab with `role: PrismTabRole.prominent` leaves the housing and becomes a separate glass circle after it, as UIKit's prominent tab does on iOS 27: the bar's height and 8 points after the housing on a horizontal bar, where the circle and housing keep the bar's width and the other tabs re-pitch, and the rail's width and 12 points below the rail on the iPhone Duo, where the rail keeps its length and moves up. The circle shows the icon only, with the label as its accessible name, and keeps its index, selection, long press and haptics like any tab; the sidebar lists it as an ordinary row. The pill never travels to the circle: pressing the circle scales it like a glass button and dims its glyph, selecting it fades the pill out in place over 0.25 seconds while the glyph takes the selected colour, and selecting a tab afterwards fades the pill in there, lifted. `PrismTabRole.search` is laid out as an ordinary tab for now. At most one tab may have each role. Bars without a role lay out exactly as before.

- Keep glass visible inside `Opacity`, `FadeTransition`, `ShaderMask`, `ColorFiltered`, `ImageFiltered`, `BackdropFilter` and saveLayer clips. Those layers give a backdrop filter an empty backdrop, and on a device the glass inside them disappeared or drew garbage, for example during a `showDialog` fade. A surface under one now draws a flat face (its tint with a hairline rim, and its shadow) and returns to glass on the first frame without the layer; a `PrismGroup` under one draws each member that way. Fading glass with `PrismVisibility` still keeps the real material throughout. The same applies under a `Transform` with a `filterQuality`, which is how Flutter scales the page behind `showCupertinoSheet`: glass on that page lost its capsule or drew it away from its icons, and now draws the flat face in place, which also halves the raster time of a sheet drag over a glass page on an iPhone (18.1 ms to 9.7 ms at the median). **Visible change:** glass under these layers was invisible or wrong before and is now a flat tinted shape.

- Add `PrismLocalizationsDelegate`, a ready-made `LocalizationsDelegate<PrismLocalizations>` for `CupertinoApp`, `MaterialApp` and `WidgetsApp`, so translating Prism's own strings no longer needs a hand-written delegate class. Its builder receives the locale and the app's `CupertinoLocalizations` where the strings are used, so a `PrismDefaultLocalizations` subclass it returns keeps Flutter's translated back, search, clear and cancel labels without loading Cupertino strings itself; `isSupported` limits it to some locales. Apps without it, and existing hand-written delegates, speak exactly as before.

- Describe Prism values and widgets in DevTools and test failures. `PrismThemeData`, every `Prism*Style`, and the optics, motion, glass, shape, haptics, stretch, system chrome, menu, toolbar and tab value classes now mix in `Diagnosticable`, so they print their fields, such as `PrismButtonStyle#1a2b3(iconSize: 20.0)`, instead of `Instance of 'PrismButtonStyle'`. Partial styles list only the fields they set. Every public widget with properties beyond its children now overrides `debugFillProperties`, so the widget inspector shows values, styles, controllers and which callbacks are set for `PrismScaffold`, `PrismSlider`, `PrismSwitch`, `PrismSegmentedControl`, `PrismSearchField`, `PrismTextField`, `PrismToolbar`, `PrismSliverAppBar`, `PrismTooltip` and the rest. `PrismSliderTick`, `PrismReservedRegion`, `PrismSystemChromeData` and `PrismEdgeBlurStrip` now print every field in the diagnostic format instead of their hand-written summaries. A subclass of a style that overrides `toString()` must take the mixin's `minLevel` parameter.

- Composite unchanged glass without allocating its shader uniforms. Every glass surface, batch and merge rebuilt and compared its full uniform list on each composited frame; they now rewrite one reused buffer in place and send the shader only the values that changed. Seven free-standing surfaces allocate about 37 KB less per frame. Rendering is unchanged.

- Hold `PrismBackButton`, including the back button a `PrismScaffold` or `PrismSliverAppBar` implies, to open a native menu of the earlier pages in its navigator, nearest first, as UIKit's back button does; choosing one pops back to it. The tap still pops one page, and VoiceOver gets a "Show menu" custom action on the button. Name a page with the new `PrismScaffold.historyTitle` or `PrismSliverAppBar.historyTitle`, or with its route's title (`CupertinoPageRoute(title:)`, `CupertinoPage(title:)`); untitled pages are left out. A current page whose `PopScope` blocks popping stays put and hears the attempt. `PrismBackButton.menu` replaces the list with your own menu, and `PrismToolbarStyle.showsBackHistory: false` turns it off. **Behaviour change:** in apps that already give their routes a Cupertino `title`, the back button now has a long-press menu and the extra accessibility action.

- Add `PrismUnion(id:, child:)`, SwiftUI's `glassEffectUnion`: in one `PrismGroup`, the outermost glass of every `PrismUnion` with the same `id` draws as one shape, the first member's shape and material over the box around all of them, however far apart they are, for example a row of format buttons built in a loop. Content, taps and semantics stay with each member. A union forms even with merging off (`spacing: 0`) and merges with neighbouring glass like one member. It needs a group and the shader renderer, and regular or clear glass with a one-radius shape. Groups without unions render exactly as before.
- Add `PrismShape.concentric(minimum:, fallback:)` and `PrismContainerShape`. A concentric shape takes each corner's radius from the shape around it, as SwiftUI's `ConcentricRectangle` does: the container corner's radius minus the larger of its horizontal and vertical gaps, never below `minimum`, so corners far from a container corner take the minimum. Every glass surface publishes its own shape as the container for the glass inside it, so nested glass in bars, toolbars and cards needs no setup; `PrismContainerShape(shape:, child:)` names a container for non-glass content or overrides the surface around it. Radii resolve each time the glass paints. Without a container the shape is its `fallback`, or a continuous rectangle of the `minimum` radius; the display's corner radius is not a container yet. Existing shapes render exactly as before.
- Add per-corner radii, ellipses and custom outlines to `PrismShape`. `PrismShape.uneven(topLeading:, topTrailing:, bottomLeading:, bottomTrailing:)` rounds each corner on its own, with continuous corners by default (`smooth: false` for circular arcs); leading and trailing swap in right-to-left text, and radii that overflow a side scale down together. `PrismShape.ellipse` fills its bounds, and `PrismShape.custom(border)` follows the outer path of any `ShapeBorder`. Glass refracts, lights and casts its shadow along each of these outlines; a custom outline reaches the shader as up to 128 points, while content clips to its exact path. These shapes share a `PrismGroup`'s backdrop but do not liquid-merge with neighbours. Existing shapes render exactly as before.

- Add `PrismThemeData.renderMode` and `PrismSurface.renderMode`. `PrismRenderMode.frosted` draws glass in a subtree, or one surface, with the frosted path that renderers without shader filters already use: the material's tint over a backdrop blur with a hairline rim and exterior shadow, without refraction, dispersion, rim lighting, reflections or face grading; the selected tab and segment labels stop refracting too. Use it where the optical pass costs too much, such as on low-end Android GPUs; `reduceTransparency: true` remains the way to drop the backdrop pass altogether and still wins over `frosted`. Null and `PrismRenderMode.auto` keep the optical shader, and existing apps render exactly as before.

- Add `PrismColorWell`, a swatch inside a hue ring that presents the native `UIColorPickerViewController` on iOS through the plugin. `onChanged` reports each selection while the picker is up and `onChangeEnd` the final color when it closes; `supportsAlpha` and `title` configure the picker, and removing or disabling the well closes it. The well is one button whose value is the color's hex code and opacity, from the new `PrismLocalizations.colorWellValue`. There is no picker off iOS: a tap runs the optional `fallback` callback, and does nothing without one. `PrismColorWellStyle` (also theme `colorWell`) sets the well's size, ring width and gap; these defaults are not yet measured against `UIColorWell`.

- Add the iOS 26 slider track configuration to `PrismSlider`. `neutralValue` starts the fill at that value, so it grows toward the thumb in either direction, and the fill still blends into the track's ends across the first and last 2%. `enabledMin` and `enabledMax` limit input to part of the range: drags, taps, keys, accessibility steps and their previews, and the limit haptic all stop at the enabled bounds, and the rest of the track and its ticks stay visible at half opacity. `ticks` takes a list of `PrismSliderTick` values drawn with the measured tick geometry instead of one per division, and `snapsToTicks` makes input, keys and accessibility steps move between the ticks inside the enabled range. `minimumValueLabel` and `maximumValueLabel` place decorative widgets before and after the track, which shortens to make room; `PrismSliderStyle.valueLabelSpacing` sets the gap (12 points). `PrismSliderStyle.showTicks` now defaults to drawing explicit ticks and still draws no division ticks. Sliders without these options look and behave as before, except that a stepped slider without a `semanticFormatterCallback` whose value sits between steps now previews the step an accessibility increase or decrease actually lands on, as it already did with a formatter.

- Add `PrismSearchField(minimized: true)`, the counterpart of `searchToolbarBehavior(.minimize)`: idle search rests as a 48-point glass toolbar button with a magnifier, expands into the focused field on tap and shrinks back once it loses focus with no text or tokens, as after cancel. The editor stays mounted throughout, a pinned search never minimizes, and Reduce Motion switches without animating. The button is named by the new `PrismLocalizations.searchButtonLabel`. **Visible change:** a search field's text, placeholder and clear button now fade with its glass under `PrismVisibility` or `PrismPresence`, as toolbar glyphs do, instead of staying fully opaque while the glass faded.
- Add search scopes and tokens to `PrismSearchField`. `scopes: PrismSearchScopes<T>(...)` shows a glass `PrismSegmentedControl` 12 points under the field while search is active (focused, or pinned open by `PrismSearchCancelVisibility.always`), growing in on the focus spring. Tokens live in the new `PrismSearchController<T>`, a `TextEditingController` that also holds typed `PrismSearchToken`s; pass it as `controller` and the field draws them as chips before the text. Backspace at the start of the text selects the last token and a second backspace deletes it, tapping a chip selects it, each chip has a Delete semantics action (the new `PrismLocalizations.deleteSearchTokenActionLabel`), clear and cancel remove tokens with the text, and `onTokenRemoved` reports removals. `PrismSearchStyle` gains `scopeSpacing`, `scopeStyle`, `tokenColor` and `selectedTokenColor`. Fields without scopes or tokens are unchanged. On iOS the engine does not report a software-keyboard backspace at the start of the text, so deleting tokens there needs a hardware keyboard, the Delete action or the clear button.

- Let apps choose what folds into the toolbar's "More" overflow menu. `PrismToolbarItem(overflow:)` takes a `PrismToolbarOverflow`: `priority(n)` sets the fold order (lower first, equal priorities from the end; `automatic` is 0), `never` keeps an item in the bar, and `always` shows it only in the overflow menu, in every layout and in a standalone `PrismToolbar`, after SwiftUI's `visibilityPriority(_:)` and `ToolbarOverflowMenu`. Add `PrismScaffold.overflowMenu` for menu-only elements after the folded items, and `PrismToolbarStyle.overflowIcon` to replace the overflow glyph. A folded item now keeps its selection (a checkmark) and destructive role, and a folded menu keeps its image and element size. **Visible change on the iPhone Duo rail:** when the actions do not fit, the rail now folds only as many items as it must, from the end, and puts "More" after the items it keeps; it used to fold every action and put "More" first. A rail whose remaining items still do not fit now scrolls instead of overflowing when its toolbar can take part in route transitions.

- Add `PrismButtonVariant.bordered`, `borderless` and `plain`, the non-glass button styles for content such as forms and cards, like SwiftUI's `.bordered`, `.borderless` and `.plain`. Bordered fills a capsule with the tertiary system fill (or its tint at that fill's opacity) and draws accent content, borderless draws accent content with no background, and plain draws label-coloured content with no background. They build no glass surface, dim while held instead of stretching, and keep the glass variants' size presets, roles, loading, disabled state, menus and theme resolution; style `tintColor` recolours their content. The fill opacity, held dimming and disabled look are stand-ins until native captures land. Existing buttons are unchanged; code that switches over `PrismButtonVariant` exhaustively needs a case for the new values.

- Fix a "multiple heroes share the same tag" error when a route that shows two `PrismScaffold`s side by side is pushed, covered or popped. Every top-level scaffold wrapped its toolbar in the route's toolbar flight; now only the first one in a route does, and the others draw their toolbar in place.
- Release the iOS system chrome observer when an engine detaches from the plugin, as in add-to-app and multi-engine hosts. It stayed in the Flutter view with its event sink after the engine went away, and a pending attach retry could still install it.

- Match the native gap between neighbouring toolbar capsules: `PrismToolbarStyle.groupSpacing` now defaults to 12 points, as measured on the iPhone Duo rail, where it was 8. **Visible change:** separate toolbar groups and standalone items sit 4 points further apart; set `groupSpacing: 8` to keep the old spacing. A `trailing` bar widget also sits 12 points from the toolbar, where it sat 8.
- Report in debug builds, once per surface, when glass sits under a layer that isolates its backdrop: `Opacity` or `FadeTransition` below full opacity, `ShaderMask`, `ColorFiltered`, `ImageFiltered`, `BackdropFilter` or a saveLayer clip. Such glass refracts an empty or offset backdrop; fade it with `PrismVisibility` instead.
- A disabled glass-variant `PrismSegmentedControl` now shows its glass track and selection: they sampled the empty layer of the disabled colour filter and disappeared, leaving only the labels. The glass now sits outside the dimmed group and keeps its full body, and only the labels dim, as a disabled native glass surface does. A disabled switch, slider or segmented control whose thumb has custom lens optics or frost, or sits under `PrismVisibility`, now paints the plain resting thumb instead of glass that sampled the same empty layer. Disabled controls without glass look exactly as before.
- `PrismSwitch` follows the iOS On/Off Labels accessibility setting (`MediaQuery.onOffSwitchLabelsOf`): the track shows the native white bar on its leading side and grey ring on its trailing side, measured from `UISwitch` on iOS 27.1, beneath the thumb. Switches look the same while the setting is off.
- Add `PrismSliderStyle.showTicks` and `tickColor`. With `showTicks: true` a slider with `divisions` draws one tick per allowed value, matching `UISlider.trackConfiguration` on iOS 27.1: 3-point dots in the new `PrismColors.opaqueSeparator`, 4 points below the track, from the thumb centre's first position to its last, beneath the thumb. Ticks are off by default because a native stepped SwiftUI `Slider` draws none; existing sliders look the same. The slider's size and hit area do not change.
- Snap a half-scrolled `PrismScaffold` large title on release, as iOS does. When a scroll the user started comes to rest with the large title row partly scrolled, the page animates to the nearer end: past the row's middle the title collapses, short of it the title expands. The snap waits for flings to stop and fingers to lift, follows reversed body lists by their distance from the top, and is skipped when the content cannot scroll far enough to collapse the title, after programmatic scrolls, for a custom `header`, and under Reduce Motion.
- **Behaviour change:** `PrismScaffold` is now opaque by default, as a native page is. Without a `backgroundColor` it paints the new `PrismColors.systemBackground` (white, or black in dark appearance; `#1C1C1E` in dark on an elevated surface such as a `CupertinoSheetRoute`, which paints no surface itself), so the previous route no longer shows through during a push or behind a sheet, and its scroll edges fade toward that color instead of only blurring. Pages that relied on the scaffold painting nothing, such as a page over a wallpaper or an image behind the scaffold, must now pass a fully transparent `backgroundColor` (`Color(0x00000000)`), which paints nothing and keeps the scroll edges blur-only as before. A page with a `backgroundColor` is unchanged. The new `PrismScaffoldStyle.backgroundColor` sets the color for a subtree through the theme's `scaffold`; the widget's `backgroundColor` still wins. `PrismColors.systemGroupedBackground` is the background behind form sections.
- **Behaviour change:** the outermost `PrismScaffold` now sets the status bar style: dark content on a light page and light content on a dark page, following `PrismTheme.brightnessOf`. Nested scaffolds leave it alone. Set `PrismScaffoldStyle.systemOverlayStyle` to choose another style, or `setsSystemOverlayStyle: false` to keep setting it yourself, for example with `SystemChrome.setSystemUIOverlayStyle`, which the scaffold otherwise overrides.
- `PrismScaffold(slivers:)` now removes the insets it applies from its slivers' `MediaQuery`, as `SliverSafeArea` does. The top, bottom and side rail insets used to stay in `MediaQuery.padding` and `viewPadding`, so a nested scroll view without its own padding, such as a horizontal `ListView` in a card, padded itself again by the bars and the 84-point rail, and a nested scaffold or `SafeArea` inherited them. A `PrismSliverEdgeToEdge` sliver still sees the side insets it does not apply. Code inside the slivers that read `MediaQuery.paddingOf` to clear the bars or rail should no longer add them.
- Use the measured native side margins for the bottom chrome on iPhone: the floating tab bar keeps 21 points from the window's sides, as it does from the bottom, and the bottom toolbar's edge groups keep 28 points. Both used an unmeasured 24. **Visible change:** a tab bar wide enough to reach its margins, such as four tabs on a 402-point iPhone, is 6 points wider (360 points, as natively), and bottom toolbar edge groups move 4 points inward. An explicit `PrismScaffoldStyle.tabBarMargin` is unchanged.
- On iOS, a `PrismScaffold` `bottomBar` and bottom toolbar without a tab bar now rest 28 points above the window's bottom edge and 10 above the keyboard, as measured for native bottom toolbars and search fields, instead of 21 points (the tab bar's margin) and flush against the keyboard. **Visible change:** these bars move 7 points up at rest and 10 points up over the keyboard. An explicit `PrismScaffoldStyle.bottomBarMargin.bottom` is unchanged, and other platforms keep their safe-area and keyboard placement.
- Add `PrismSystemChromeScope`, which starts a fresh system chrome scope for a subtree drawn as its own window, such as a scaled device preview. Scaffolds and sliver app bars inside it take their safe area from the subtree's own `MediaQuery` instead of the enclosing scaffold, use the scope's `PrismSystemChromeData` (none by default) instead of the device's rail, size class and reserved regions, ignore the device's Dynamic Island, and leave the status bar style to the host. Before, a nested scaffold in a preview on an iPhone Duo reserved an empty strip for the host's rail even with `placement: PrismChromePlacement.bottom`. Apps without the scope behave as before.

- Add `PrismSystemChromeData.layoutMargins`: the window's minimum leading and trailing layout margins, which the iOS plugin now reports from UIKit's `systemMinimumLayoutMargins` with each system chrome update, and 16 on each side when the platform reports none. `PrismScaffold` and `PrismSliverAppBar` titles now sit on its leading side, as native titles do, instead of a constant 16 points. **Visible change:** on the folded iPhone Duo the bar titles move from 16 to 20 points from the leading edge, in line with the native title and inset grouped sections, and a centred title has 4 points less room on each side. The 402-point iPhone keeps 16, as do sheets, other platforms and iOS versions before 27.1, which send no system chrome report. An explicit `PrismNavigationBarStyle.gutter` still wins.
- Match the iPhone Duo navigation bar to native: its 58-point bar is now a 48-point control row plus the 10-point bar frame beneath it, as the 54-point iPhone bar is 44 plus 10. The title centres in the 48-point row, 5 points higher than before, as the native title frames do, and the hard scroll edge and its hairline end at the native 82-point bar frame instead of 10 points lower. Content still starts at 82 points, and the row still grows for large text at the same sizes. **Visible changes on the Duo:** titles in the bar move 5 points up; the hard edge is 10 points shorter; the soft edge reaches 50 points past the control row, 10 points shorter, as it does on iPhone; an `accessory` under a Duo title sits 10 points higher, directly under the control row as on iPhone; with horizontal bars, a large title below a glass `PrismTitle` or without an inline title gains the 10-point lead it has on iPhone. **Behavior change:** the Duo's default `PrismNavigationBarStyle.controlRowHeight` is now 48 and its default `contentSpacing` 10, so an explicit `controlRowHeight: 58` there now makes a 68-point bar; use 48.
- `PrismScaffold`'s top and bottom scroll edges now span the whole page beside a docked sidebar, under the system rail and the side safe-area insets, as native bar backgrounds and scroll edge effects do. They took the content column's width, so on the iPhone Duo the blur and the hard style's hairline ended in a visible vertical line where the rail began. The bar's titles and controls stay in the content column. **Visible change:** with a rail, and on a landscape iPhone, the scroll edges and the hard hairline reach the window's sides; portrait pages without a rail and pages beside a docked sidebar are unchanged.

- Adding or removing a bar `subtitle` beside a `PrismTitle` no longer moves its avatar. The bar sprang its title row to the new height while the capsule snapped, so for the spring's duration the title was squeezed into the row or centred in it, and the avatar shrank and jumped. The subtitle now springs in on the title's composition spring, growing the glass downward under the title line, and `PrismSliverAppBar` springs its title row with the title as `PrismScaffold` does, so avatar and inline-leading changes no longer jump in sliver bars either. **Visible changes:** with a subtitle, a `PrismTitle` keeps its 17-point title (it dropped to 15, which stays the size for a plain text title over a subtitle), and its glass becomes a continuous rounded rectangle at the one-line capsule's radius instead of a taller capsule, as natively. Without a subtitle the capsule is unchanged.
- `PrismSliverAppBar` now lays out its leading control, toolbar, trailing widget and titles with the same code as `PrismScaffold`, so the two bars can no longer disagree. **Visible changes for sliver bars:** controls stay inside the horizontal safe area and a system rail (on the iPhone Duo they ended under the rail), and beside a corner status bar; a wide leading widget stops before the trailing controls when `PrismNavigationBarStyle.contentPadding` has horizontal insets; a title no longer gains a spurious control gap from horizontal `contentPadding`; an explicitly centred title too wide for the space beside the controls takes that whole space instead of shrinking to the centred width; controls centre in the control row instead of in a row grown by a title capsule or bottom `contentPadding`. **Visible changes for both bars:** a control taller than the control row hangs from the row's top instead of rising above it, as the toolbar already did; an empty leading or trailing widget no longer reserves room beside the title; and a `trailing` widget meets a corner status bar the way the toolbar does, instead of keeping 16 points from it.
- Place the sidebar toggle as a bar control. With the sidebar on the trailing side (a left-hand system rail in a left-to-right layout), a `trailing` widget no longer overlaps the Show sidebar button; it sits 8 points before it. **Visible change:** a leading-aligned title beside the Show sidebar button now starts 12 points after it, at x 80 on the unfolded iPhone Duo as natively, instead of 20 points after it.
- Document `PrismNavigationBarStyle.gutter` as the titles' inset from the bar's edges. It never moved the bar's controls, which keep the measured 16-point edge; `contentPadding` moves both.
- Stop a toolbar item jumping sideways as it enters or leaves a capsule that is not pinned to one edge, such as a centred toolbar. The item's reveal anchor was re-guessed every frame from that frame's edge movement and flipped between left and right; it now follows the capsule's still point measured over the whole transition.
- Add `PrismButton.toggle(selected:, onChanged:)`, an on/off glass button: regular glass while off and prominent while on, as a native glass toggle button. It reports a toggled state to accessibility, not selection. `PrismPressable` gains `toggled` for custom toggles.
- A `PrismFormRow` without a `child` is now one accessibility element, as a native list row: VoiceOver reads the label together with the trailing control's state and action, for example "Wi-Fi, switch, on", where it used to read the label and an unnamed switch separately. **Behavior change:** if such a row's trailing `PrismSwitch` also sets `label` to the same text, remove it, or the name is read twice. A row with several controls should put them in `child`, which keeps one element per control.
- Keep the sidebar toggle at the same height as the sidebar hides and shows. The Show sidebar button was centred in the control row, while the Hide sidebar button sat at the safe-area top, ignoring `PrismNavigationBarStyle.contentPadding` and a corner status bar; both now sit at the top of the navigation bar, computed once. **Visible change:** with a title on the iPhone Duo, or with a control row taller or shorter than 48 points, the Show sidebar button moves up to the bar's top; with a top `contentPadding` or a corner status bar, the Hide sidebar button moves to match. The sidebar's last row now rests above the home indicator instead of under it.
- Keep 12 points between a `PrismFormRow` label and its `trailing` control when the row has no `child`, as with a child. The label padded its own end and the trailing control added its own gap, so the label stopped 24 points short and a long label wrapped or ellipsized 12 points early. A label beside a `child` may now be up to 60% of the row wide, where its padding counted against that share. **Visible change:** long labels in rows without a `child` get 12 more points before they wrap.
- Stop the scroll-edge blur sampling a vertically mirrored backdrop on Android devices that use Impeller's OpenGL ES backend.
- Glass and native menus now follow the app theme's brightness: `PrismTheme.brightnessOf` resolves the nearest `PrismTheme` brightness, then the `CupertinoTheme` or `MaterialApp` theme, then the platform. A `MaterialApp(themeMode: ThemeMode.light)` on a dark-mode phone gets light glass, and a `CupertinoApp` without a brightness no longer opens light menus over dark glass.
- `PrismTheme` is now an inherited theme, so `showDialog` and routes built with `InheritedTheme.capture` keep the brightness, tint and styles of the subtree that opened them.
- `CupertinoDynamicColor` values such as `CupertinoColors.systemBlue` now resolve wherever Prism takes a color: theme `tint`, `foregroundColor` and `textStyle`, every color and text style color in the component styles, glass and optics tints, scroll edge and scaffold background colors, toolbar item foregrounds and `PrismSelection.color`. They follow `PrismTheme.brightnessOf`, so a `PrismTheme(brightness:)` override picks the matching variant, and use the high-contrast and elevated variants when Increase Contrast is on or inside a `CupertinoUserInterfaceLevel`. Before, they always showed their light variant.
- Honor the iOS Reduce Motion setting. Motion checked only `MediaQueryData.disableAnimations`, which iOS never sets, so lens, lift, title, toolbar, scroll-edge and stretch motion kept playing; it now also follows `MediaQueryData.reduceMotion`. A slider or switch drag is no longer cancelled by an unrelated `MediaQuery` change while reduced motion is on.
- Expose `PrismScaffold` and `PrismSliverAppBar` titles as level-one headings, so the VoiceOver headings rotor finds them. Only one of the inline and large titles is in the semantics tree at a time, as before.
- Give every tap target one labelled, typed semantics node. A `PrismMenuRegion` with a trigger is now one element labelled by its child, including an image child: a button for a tap trigger, or an element with a long-press action for a long-press trigger. `PrismMenuRegion.builder` still adds nothing, so a `PrismButton` that calls `show` stays the only element. A `PrismTextField` is now one full-height node that carries its label and tap-to-focus action, instead of a label node above an unlabelled field node, and a label that falls back to the placeholder is no longer read twice. The text and search fields' tap-to-focus areas no longer add an extra tap action. `PrismPressable`, the switch, slider and segmented controls, and the text and search fields no longer absorb neighbouring text into their labels.
- Step a focused `PrismSlider` with the Up and Down arrow keys, by the same step as Right and Left. Under `NavigationMode.directional` Up and Down still move focus.
- Touching a `PrismSwitch`, `PrismSlider` or `PrismSegmentedControl` no longer takes focus, so a focused text field keeps its keyboard. Tab and the activation keys still reach the control.
- The Flutter fallback menu (Android, and iOS before 17.4) now opens in a plain `CupertinoApp`. When the app supplies no Material localizations, the menu borrows English ones for its own labels only, so the `DefaultMaterialLocalizations.delegate` workaround is no longer needed; apps that register Material localizations keep using theirs.
- Fallback menu rows with a checkmark now report their checked or mixed state to TalkBack and VoiceOver, and rows in a `singleSelection` section or submenu are announced as one exclusive group. The fallback menu now opens on the root navigator and converts its anchor into the root overlay's own coordinates, so a menu opened inside a nested navigator, or in an app that does not fill the screen from its top-left corner, is no longer clipped or misplaced.
- A menu opened by `PrismButton.menu`, `PrismToolbarItem.menu` or `PrismMenuRegion`, native or the Flutter fallback, now closes when that widget is removed, for example when its route is popped while the menu is open, and its action callbacks no longer run afterwards. A menu opened by another widget stays open, even if the removed one was still waiting for its own menu to appear. Menus opened with `prismMenus.show` are unchanged.
- Keep the `PrismScaffold` body mounted when `tabBar` or `backgroundColor` switches between null and a value, so scroll positions and state in the body survive.
- Include the bars a `PrismScaffold` covers in its body's `MediaQuery.viewPadding`, not only `padding`, so `viewPadding` is never smaller than `padding` and `SafeArea(maintainBottomViewPadding: true)` clears the tab bar. `PrismScaffold.contentInsetsOf` and nested Prism chrome still use the physical safe insets.
- `PrismSliverAppBar` and `PrismScaffold` depend only on the `MediaQuery` fields they use, so the app bar no longer rebuilds on every frame of a keyboard animation.
- Read reversed scroll views as they appear on screen. With a `PrismScaffold` body such as a chat's `ListView(reverse: true)`, the top scroll edge now shows while content runs above the bar and the bottom one while it runs below the bottom bar; the large title and hide on scroll follow the distance from the top; pull to refresh starts from a pull at the top; and a status-bar tap scrolls to the top, the oldest message. All of these ran upside down before. `PrismScrollEdge.fade` follows the physical edges too, including horizontal lists in right-to-left layouts. Forward lists are unchanged, except that a status-bar tap on a list whose content starts before offset zero (a `CustomScrollView` with `center`) now scrolls to the content's top instead of to offset zero.
- `PrismTooltip` keeps its bubble clear of the device safe area even below an ancestor that zeroed the inherited padding, and no longer joins the trigger's `PrismGroup`. Set the new `useRootOverlay` to show the bubble above chrome hosted in an outer overlay.
- Place the `PrismTooltip` bubble during layout instead of while building it. A tooltip shown while a sheet was pushed filled the overlay with an error until it hid, and a bubble stayed where its target had been when the target moved; it now follows the target every frame. The bubble now centres on the target as drawn, so it also lines up with a target inside a scaled page.
- Choose the glass a `PrismTransition.matchedGeometry` visibility grows from, or flows back into, at its first paint instead of while building. Toggling the visibility in the frame a sheet was pushed turned the whole glass group into an error until the page rebuilt. The nearest glass is now measured from that frame's layout rather than the previous one.
- Paint the sidebar's frost behind its content instead of around it, so the Hide sidebar button's glass no longer renders inside the frost's backdrop pass. In right-to-left layouts and while the sidebar slides, the button refracted an offset backdrop; it now refracts what is behind it, as the Show sidebar button does. Layout, hit testing and semantics are unchanged.
- Skip the backdrop pass of glass faded fully out through `PrismPresence` or `PrismVisibility.driven`, such as the inline title capsule while the large title shows. It reappears without a rebuild.
- Add `PrismSliverFormSection`: a `PrismFormSection` for a `CustomScrollView` or `PrismScaffold.slivers` that builds its rows from `itemBuilder` and `itemCount` only as they near the screen, with the same header, footer, separators, rounded corners and `PrismFormStyle`.
- Prism's spoken labels and announcements now follow the app locale. Add `PrismLocalizations`, with one getter per string Prism speaks, and `PrismDefaultLocalizations`, its English implementation. With no setup, the back label, search placeholder and the search and text field clear and cancel actions come from Flutter's `CupertinoLocalizations`, so apps that register `GlobalCupertinoLocalizations.delegates` hear them in their language; the other strings are English. Register a `LocalizationsDelegate<PrismLocalizations>` that returns a `PrismDefaultLocalizations` subclass to translate the rest; construct it with the locale's `CupertinoLocalizations` to keep Flutter's translations for the strings it does not override. See the [component guide](doc/components.md#spoken-labels-and-localization).
- Add per-widget overrides for the strings that had none: `PrismScaffold.overflowLabel`, `showSidebarLabel`, `hideSidebarLabel` and `refreshingAnnouncement`.
- `PrismSearchField.placeholder`, `clearLabel` and `cancelLabel`, `PrismTextField.clearLabel` and `PrismBadge.semanticLabel` are now nullable, and null means the `PrismLocalizations` string. Passing a string works as before; only code that reads these fields as a non-null `String` needs a change.
- The English clear actions now read "Clear" instead of "Clear search" and "Clear text", and the search cancel action reads "Cancel" instead of "Cancel search", matching Flutter's Cupertino wording so that they can be translated. Pass `clearLabel` or `cancelLabel`, or override them in a `PrismDefaultLocalizations` subclass, to keep the old wording.
- **Visible change:** glass follows the iOS Reduce Transparency setting, as native does. While it is on, glass buttons, toolbars, the tab bar, and search and text fields render as an opaque fill (white in light appearance, a dark grey in dark) with a hairline rim and their usual shadow; prominent glass becomes its opaque tint; the tab bar and segmented selection pill becomes an opaque grey (black in dark); a navigation `PrismScrollEdge` becomes an opaque bar background with a hairline; the sidebar becomes opaque; and `PrismEdgeBlur` and `PrismScrollEdge.fade` keep their fades without blurring. None of them runs a backdrop pass. Switches, sliders and resting thumbs are unchanged, as natively. Add `PrismThemeData.reduceTransparency` to force either rendering; null follows the device. The values were measured on iOS 27.1 ([spec](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/native_accessibility_display.md)).
- Add `PrismToolbarItem(prominent: true)` and `PrismToolbarItem.menu(prominent: true)` for a primary action such as Done or Add. It stands alone in a capsule of tinted glass with a white glyph, as a prominent `PrismButton` does, and splits the loose run or `PrismToolbarGroup` it sits in, in the top, bottom and rail placements and in `PrismToolbar.group`. It never grows out of or morphs into glass of another tint, on the page or across a route transition. In a route transition, toolbar capsules now only pair with or grow out of capsules of the same glass, so a group restyled with its own `glass` tint no longer morphs into a capsule of another tint.
- Toolbar icons now default to the label color (black in light appearance, white in dark), as native bar buttons do, instead of the accent tint. Set `PrismToolbarStyle.foregroundColor` or an item's `foregroundColor` to tint them.
- **Behavior change:** regular glass `PrismButton` labels and icons now default to the label color (black in light appearance, white in dark) instead of the accent tint, as native glass buttons do (measured on iOS 27.1 in UIKit and SwiftUI). Destructive buttons stay red and prominent buttons stay white on the accent. To keep accent labels, set `PrismButtonStyle(foregroundColor: ...)` on the button or in the theme: `PrismThemeData(button: PrismButtonStyle(foregroundColor: ...))`.
- `PrismThemeData.foregroundColor` now means one thing: the literal color for icons and labels Prism would otherwise draw in the accent, which are the selected tab and every sidebar icon. The selected sidebar icon now takes it too; before, only unselected sidebar icons did. **Behavior change:** regular buttons and toolbar icons, including `PrismBackButton`, no longer take the theme's `foregroundColor`. Move the color to the component style instead: `PrismThemeData(button: PrismButtonStyle(foregroundColor: ...))` or `PrismThemeData(toolbar: PrismToolbarStyle(foregroundColor: ...))`.
- Add `PrismButtonRole` (`cancel`, `confirm`, `close`, `destructive`) and `role` on `PrismButton`, `PrismButton.icon`, `PrismButton.menu`, `PrismToolbarItem` and `PrismToolbarItem.menu`. `confirm` takes the prominent look and, in a toolbar, its own tinted capsule; `close` shows the system close glyph when no icon is given, so `PrismButton.icon` no longer requires an `icon` with that role; `cancel` keeps the regular look; `destructive` draws the system red, in a toolbar too. Flutter's semantics cannot express these roles, so they change the look only. `PrismButton.destructive` is deprecated in favour of `role: PrismButtonRole.destructive` and keeps working.
- Add `PrismToolbarItem(sharedBackground: false)`, like SwiftUI's `sharedBackgroundVisibility(.hidden)`: the item, such as an account avatar, splits the capsules around it and keeps a standalone item's slot, badge and semantics, but draws no glass. A toolbar holding one slides with its page instead of morphing across a route transition.
- **Visible change:** glass and the palette follow the iOS Increase Contrast setting (`MediaQueryData.highContrast`), as native does. While it is on, regular glass takes the most opaque body of the Liquid Glass setting in light appearance and a dark, nearly opaque body in dark; `PrismColors` returns the high-contrast blue, green and tertiary label, so the default accent, switches and sliders follow; prominent blue glass uses its high-contrast colour, and dark prominent buttons get black labels. Add `PrismColors.highContrast`; `PrismTheme.colorsOf` sets it from the setting. The values were measured on iOS 27.1 ([spec](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/native_accessibility_display.md)).
- Resolve the stretch of entering and leaving glass when it paints instead of while building. Pushing a sheet while a matched transition was in flight showed an error for a frame, and glass growing from a neighbour that moved trailed it by one frame (up to 8 points for a neighbour moving 8 points a frame); it now follows the neighbour's position in the same frame. With a still neighbour only the first frame of an entry changes: the glass, still transparent, now starts inside the neighbour as in the rest of the transition, so the neighbour takes its merged look one frame earlier.
- Fix the rail's "More" overflow menu. A folded `PrismToolbarItem.menu` now reports its choice to its own `onSelected`; before, the value was dropped. A disabled menu item now folds into a disabled row instead of an enabled submenu. A dismissal without a choice calls no item's `onSelected`.
- Add `subtitle` to `PrismMenuAction`, `PrismSubmenu` and `PrismMenuDeferred`. Native menus show it as the row's `UIMenuElement.subtitle`, and the Flutter fallback menu draws it as a second line in the secondary label color.
- Add `primaryAction` to `PrismButton.menu` and `PrismToolbarItem.menu`: a tap runs it and a long press opens the menu, like SwiftUI's `Menu(primaryAction:)`. VoiceOver and TalkBack get the tap action plus a "Show menu" custom action. Without `primaryAction`, nothing changes.
- Add `PrismLocalizations.showMenuActionLabel` ("Show menu") and `PrismMenuRegion.builder(trigger:)`. A builder region whose control opens the menu on long press can pass `trigger: PrismMenuTrigger.longPress` to add the "Show menu" custom action to that control.
- A `PrismMenuRegion` with a long-press trigger now also offers a "Show menu" custom accessibility action, so VoiceOver users can find its menu in the actions rotor. Its long-press action is unchanged.
- Add `titleMenu` and `onTitleMenuSelected` to `PrismScaffold` and `PrismSliverAppBar`, like SwiftUI's `toolbarTitleMenu`. The inline title shows the native indicator (a chevron in a filled circle) and opens the menu on tap; VoiceOver reads it as a heading button. The large title stays a plain heading without the indicator.

## 1.3.0

- Glass dispersion now splits the rim into a full spectrum. It is a share of the bend: red bends `0.2 × dispersion` less than the rim and blue that much more, sampled densely along the bend, so the colours run smoothly instead of separating into red and blue copies. Similar values look similar at typical refraction; `PrismOptics.dispersion` now accepts up to 3.
- Give held tab and segmented pills native's edge: the dark outline now runs all the way round, the white rim inside it lights the pill's top and bottom edges as native's does, at a constant strength that no longer depends on the content behind it, and the face darkens evenly by about 6% instead of only under its top edge. The pill now stays outlined on black and white pages alike. In light appearance the held slider knob gets the same outline, rim and face. Lens sizes scale with the pill's thinner side, so a pill in the vertical rail matches one in the bar.
- Soften the bent image where glass disperses, across the bend by about a third of the split, so a strongly dispersing rim reads hazy instead of sharp. Glass without dispersion is unchanged.
- Lifted lenses (tab pill, segmented selection, switch thumb, slider knob) disperse the same way as glass, in the backdrop and in the refracted labels and icons, instead of with a separate along-rim split. Set the strength with the new `PrismLensStyle.dispersion` (default 1). `PrismLensStyle.chromaticAberration` and `chromaticBand` are deprecated and no longer have an effect. `PrismTabBarStyle.rimRefraction` scales the new dispersion.

## 1.2.0

- Add `PrismTransition.matchedGeometry`, SwiftUI's default glass transition: glass shown by a `PrismVisibility` inside a `PrismGroup` grows out of the nearest other glass in the group and flows back into it on exit, with the neighbour swelling as it lets go. It needs shader filters and a neighbour; without them the glass materializes. `PrismTransitionStyle.matchedScale` and `pulse` tune it. Code that switches exhaustively over `PrismTransition` needs the new case.
- Glass shown by `PrismVisibility(visible:)` with the default materialize transition now settles from 1.2 times its size, as `glassEffectTransition(.materialize)` does. This includes toolbar groups appearing and leaving. `PrismTransitionStyle(materializeScale: 1)` keeps the earlier in-place fade; `PrismVisibility.driven` and `PrismPresence` are unchanged.
- Keep a title that is not a plain `Text` in the control row on the iPhone Duo's horizontal bar. The automatic large title row there took any title widget, so a segmented control or a self-styled title sat in the expanded row and slid into the bar on scroll without changing size. Pass `largeTitle` or `PrismTitleDisplayMode.large` to expand such a title.
- Antialias the edge of the tab bar's glyph lens, so an icon bent onto the rim of a pill held between two tabs no longer ends in a stepped edge.
- Add `PrismPlatform` and `PrismOSVersion`: the iOS version with ordered comparisons, capability checks, and fold state. `PrismSystemChromeData` gains `hasHinge` and `posture` (`PrismFoldPosture`), and `PrismPlatform.hingeAngle` reports the live hinge angle in degrees on iOS 27.1 and later.
- Export `PrismSystemChromeData`, `PrismReservedRegion`, `PrismSizeClass` and `PrismFoldPosture` from the main library as well as `primitives.dart`.
- Default the title of a `PrismScaffold(sheet: true)` that overlaps the sensor rail (a folded iPhone Duo sheet) to the 17-point inline size instead of the 28-point in-row large title. Native keeps 28 points there; set `PrismTitleDisplayMode.inlineLarge` or `.large` to restore it.
- Add `PrismTextField`: a glass text editor with secure, multiline, length-limited and clearable input, styled through `PrismTextFieldStyle` and the theme's `textField`.
- Add `PrismFormSection`, `PrismFormRow` and `PrismTextFormField`: inset grouped forms with the native row metrics, working with Flutter's `Form` validation, styled through `PrismFormStyle` and the theme's `form`.
- Add `PrismTooltip`: a glass bubble on hold or pointer hover, styled through `PrismTooltipStyle` and the theme's `tooltip`.
- Restore the constant rim light on a held segmented or tab pill. 1.1.0 scaled it by the content behind the pill, which removed the pill's outline over dark content.

## 1.1.1

- Keep a `PrismScaffold(sheet: true)` page mounted when a fold or resize adds or removes the side rail, so state inside the sheet, such as typed text or a scroll position, survives. 1.1.0 rebuilt the page on each change.

## 1.1.0

- Add rubber-band stretch physics (`PrismStretchPhysics`, `PrismRubberBand`) and liquid glass merging for grouped surfaces.
- Stretch the tab bar housing with the measured native flex law: strain grows slowly while the finger is over the bar and faster past its edge, with cross-axis conservation, and the lifted pill rides the housing instead of scaling separately. `PrismStretchPhysics.evaluate` takes an optional `origin` for the touch-down point.
- Scale the lifted lens rim light by the content behind it, so the pill no longer shows a bright outline over dark content, and keep the touch glow under the finger.
- Merge scaffold toolbar capsules that sit in different slots, such as the back button and the adjacent action capsule, when a press brings them together.
- Move the scaffold accessory row down with the large title when the page is pulled down, instead of leaving it pinned under the moving title.
- Give lifted control lenses their own backdrop inside a shared chrome group, so a segmented control in a scaffold accessory always shows its track through the lens.
- Let `PrismScaffold(sheet: true)` take its bar and title rules from the sheet's shape on devices with a sensor rail: a sheet clear of the rail uses the horizontal bar and the 34-point expanded title, as the native form sheet does, and a sheet that overlaps the rail keeps the rail and the 28-point title.
- Add `PrismSliverEdgeToEdge`, a `PrismScaffold.slivers` entry that spans the full width so a horizontal list rests inside the side rail inset but scrolls under it, as SwiftUI scroll views do.
- Update unkeyed toolbar icon actions in place when only their label or icon changes; a changed icon cross-fades instead of the capsule collapsing and regrowing.

## 1.0.1

- Default the glass segmented control to a 44-point track and a 36-point selection, the height of a standard navigation toolbar capsule, so it fits a 44-point title row. 1.0.0 used the 48 points measured on the iPhone Duo, where toolbars are taller. Set `PrismSegmentedStyle(trackHeight: 48, thumbHeight: 40)` in 48-point bars.

## 1.0.0

### Breaking Changes

- Unify all public types under the `Prism*` prefix (`Prism.initialize`, `PrismSurface`, `PrismGlass`, `PrismShape`, `PrismTheme`, `PrismColors`, `PrismButton`, `PrismSwitch`, `PrismSlider`, `PrismSegmentedControl`, `PrismSearchField`, `PrismTabBar`, `PrismToolbar`, `PrismScaffold`, `PrismSliverAppBar`, `PrismScrollEdge`, `PrismVisibility`, `PrismMenu`, `prismMenus`, etc.) and prefix all previously unprefixed menu enums.
- Separate core consumer exports (`package:liquid_prism/liquid_prism.dart`) from low-level building blocks (`package:liquid_prism/primitives.dart`) and fold `liquid_menu.dart` into the main barrel.
- Adopt a strict widget vs. style split: visual, geometry, optical, motion, padding, and haptic overrides move into immutable `Prism*Style` classes; widgets take semantic and behavioral inputs directly.
- Consolidate `LiquidPrismToolbarGroup` into `PrismToolbar.group`, `LiquidPrismScrollFade` into `PrismScrollEdge.fade`, and `LiquidPrismPresence` into `PrismVisibility.driven` (with `PrismPresence` available in `primitives.dart`).
- Remove internal shader plumbing parameters from public `PrismSurface` (moved to internal `RawPrismSurface`).
- See [doc/migration-1.0.md](doc/migration-1.0.md) for the complete symbol mapping.

### Features

- Add a glass segmented control. `PrismSegmentedStyle(variant: PrismSegmentedVariant.glass)` gives the track a glass capsule with a tinted selection, matching a segmented picker in an iOS toolbar, for controls that float over content. `glass` selects the track material.

### Fixes & Improvements

- Implement `operator ==` and `hashCode` on `PrismThemeData` and every immutable style, optics, motion, badge, tab, toolbar, and menu data class, fixing spurious `PrismTheme` descendant rebuilds.
- Resolve every label and title through one typography chain: native metrics, the app font, `PrismThemeData.textStyle`, the component text style, then the local style. Buttons, segments and tabs no longer inherit the ambient `DefaultTextStyle`, so they render correctly without a `Material` ancestor, and toolbar labels, titles, subtitles, search text, sidebar rows and badges now follow a custom app font.
- Add `PrismThemeData.textStyle` as the shared base for all Prism typography.
- Keep destructive prominent buttons red when the theme sets `PrismButtonStyle.tintColor`; a local tint still wins.
- Keep regular glass frosted at fractional device-pixel positions. The blur fill is now clipped to whole device pixels, so a surface that is scaled, animated or laid out between pixels no longer drops its frost. This removes the tab bar flicker while its selection is pressed and held.
- Reorganize `lib/src/` and `test/` into domain modules (`core`, `theme`, `rendering`, `controls`, `navigation`, `menu`) and move research probes, specs, and benchmarks into `research/`.
- Enable strict static analysis (`strict-casts`, `strict-inference`, `strict-raw-types`, `--fatal-infos`) across both the package and `example/`.
- Upgrade CI to run iOS SwiftPM unit tests, CocoaPods podspec validation, and Conventional Commit PR checks. Pushing a `v*` tag verifies the versions, runs the checks, creates the GitHub release from the changelog, and can publish to pub.dev and deploy the API docs.

## 0.20.1

- Keep scroll extent stable while the navigation bar hides or returns. The pinned clearance follows the bar without shifting ordinary rows a second time.
- Bring the soft edge back with the bar and remove its blur when the bar is fully hidden. Status bars and pinned accessories keep their own edge protection.
- Keep a custom header's threshold title pinned under automatic minimization. Restore 16 points of body clearance below a top accessory on the Duo.

## 0.20.0

- Match iPhone Duo navigation title defaults in scaffold and sliver app bars. A rail title uses a 28-point bold face, or 22 points alongside a subtitle. Inline mode uses 17 or 15 points.
- Add `GlassToolbarTitleDisplayMode` with `automatic`, `inline`, `inlineLarge` and `large`. Set it through `GlassNavigationBarStyle.titleDisplayMode`.
- On a vertical rail, automatic minimization reveals the title on reversal and adjusts the top content inset with the bar. Use `onScrollDown` with `atScrollEdge` to restore at the top, and set safe-area adjustment to `disabled` for a fixed inset. `onScrollUp` restores the bar at the top.

## 0.19.0

- Leave 12 points between a standard top bar's controls and the body (`LiquidPrismScaffold.topBarClearance`), where it was 10. Rail, sidebar and corner layouts keep 16, and `GlassNavigationBarStyle.contentSpacing` still overrides it.
- End the soft top scroll edge's fade at the bottom of a glass title (a `LiquidPrismTitle` or principal toolbar items), where it ran 50 points past the bar as it does under a text title. The fade keeps bare text legible and glass carries its own material, so a bar with a large title or an accessory still fades past it. Scaffold and sliver bars alike; the hard style is unchanged.
- On vertical-rail layouts (iPhone Duo), reveal an automatic scaffold bar with an inline title on scroll up, as SwiftUI does there, where it stayed hidden until the content reached the top. `minimizationRestoration: atScrollEdge` keeps the old restoration.
- Bring an `atScrollEdge` bar back in with the content's top. It stayed fully hidden while scrolling back up and appeared at once at offset 0, so it trailed the content; it is now never hidden over more than the content has scrolled.
- Keep the top scroll edge when a bar hides on scroll down where there is no status bar above the content (the iPhone Duo's outer display). It handed over to the compact status-bar edge, which is empty there; the bar's own edge now follows it off screen and leaves its fade at the top, as native does.

## 0.18.1

- Place a title's inline leading as far from the capsule's start as from its top and bottom by default, at every capsule height. A 22-point leading starts 11 points in on a top bar and 13 on a rail, and a 32-point avatar 6 and 8, where the start was a fixed 12 however tall the capsule grew. An explicit `leadingPadding` is still used as given.
- Add `GlassTitleStyle.leadingCornerRadius` for a leading that isn't a circle. It defaults to half of `leadingSize`; a rounded-square logo that passes its radius moves in until its corners clear the capsule's rounded end by as much as its top and bottom do.
- Give a `LiquidPrismTitle` the full top scroll edge, as a text title has, down to the bottom of the bar so its capsule sits inside it. Scaffold and sliver bars alike. It took the compact edge over the status bar before (none on the iPhone Duo, which has no status bar above the content), and the sliver bar drew no edge for it.

## 0.18.0

- Sample the backdrop bilinearly again under Flutter 3.50. Its `ImageFilter.shader` reads the filter input with nearest-neighbour sampling unless the filter asks otherwise, which pixelated glass refraction and the tab lens and left boxy steps in the edge blur. Every shader filter now requests `FilterQuality.low`, the sampling the package had before 3.50.

## 0.17.0

- Stop smearing content at the screen edge under the scroll edge effect. Its blur and haze drop samples past the strip and reweight the rest, as native bars do (Core Animation's `inputNormalizeEdges`), where they repeated the edge row before. Content below the strip no longer bleeds into the haze either.
- Blur the scroll edge as widely as native: the variable blur defaults to sigma 3 (hard 4) and the haze to 32, where 1.5 (2) and 16 had been read from native radii as sigmas. Content under the edge now blurs instead of keeping its sharpness under a faint glow. Set `GlassScrollEdgeStyle(sigma:, haze:)` to keep the old look.
- Fade the scroll edge under a bottom bar to 0.45 by default (`GlassScrollEdgeStyle.defaultBottomFadeOpacity`), as measured under native bottom bars, where it used the top's 0.5.
- Scroll a bar that hides on scroll down away with the content: it now moves one for one from the first point (`minimizationThreshold` defaults to 0 for `onScrollDown`), travels past the top of the screen, and keeps full presence instead of fading and blurring out as it went. Scaffold and sliver bars alike.
- Grow the top scroll edge back smoothly when such a bar is revealed. Its blur appeared at full strength around the Dynamic Island at the start of a reveal; the scaffold now keeps the compact status-bar edge while the bar is gone, and the sliver bar brings its edge back with the bar.
- Lead automatic inline titles when the bar has more than one action, and on the folded iPhone Duo outside sheets. Sheets there, the unfolded Duo and other iPhones center a title that fits.

## 0.16.1

- Center a scaffold's `bottom` toolbar content on the window, where it was centered in the room between the leading and trailing groups, so a count or label beside one edge item no longer sits off center.
- Inset a scaffold's bottom toolbar groups by the floating tab bar's 24-point side margin, so an edge item no longer sits flush against the window's edge and under the display's rounded corner.

## 0.16.0

- Split toolbar items by axis on vertical-rail layouts (iPhone Duo), as SwiftUI does. An item with an icon moves into the rail; a text-only item or custom widget now stays in a horizontal bar: text top items keep the top bar on their own side, in the bar's glass capsule, where every top item moved into the rail before. Bottom items with an icon now sit at the rail's bottom, above any tab bar there, instead of in the bottom bar; text and custom bottom items keep the bottom bar. A group moves only when all of its items can.
- Add `GlassToolbarItem(axisBehavior:)` and `GlassToolbarAxisBehavior` (`automatic`, `horizontalOnly`, `verticalPreferred`), matching SwiftUI's `axisBehavior(_:)`, to override that inference. A custom widget that should stay in the rail needs `verticalPreferred`.
- Add `LiquidPrismScaffold.hiddenScrollEdges`, matching SwiftUI's `scrollEdgeEffectHidden(_:for:)`, to drop the top or bottom scroll edge effect on its own, such as under a floating selection bar.

## 0.15.0

- Require Flutter 3.50 and Dart 3.14. Material and Cupertino now come from the `material_ui` and `cupertino_ui` packages, which Flutter 3.50 makes the home of its design libraries, so an app that installs its theme through `material_ui` themes the fallback menu.
- Cover a box's edge pixels fully with its edge fade. A box at a fractional position, such as a scrolled list or an animating sheet, no longer shows a hairline of unfaded content along the strip's outer or side edges.
- Keep edge fades smooth under Impeller's SDF renderer, which since Flutter 3.50 draws linear gradients without dithering. Long, low-contrast fades banded into visible steps there.

## 0.14.0

- Give a scaffold with an `accessory` the full top scroll edge whatever its bar holds, including an accessory with no top bar, as in a search header.
- Give every non-sheet scaffold with top chrome a top scroll edge. Actions-only bars, glass-title bars and bars minimized on scroll down take a compact edge over the status bar that ends as far below the Dynamic Island as the island sits below the screen's top edge (the status bar's bottom without an island); a revealed bar grows it back to the full edge. `scrollEdge: false` still turns both edges off.
- Draw rim reflections as one continuous line: the regular rim mirror and the `reflection` band average the surroundings along the edge with Gaussian weights over 15% of the short side (3 to 12 points each way), so nearby detail no longer shows as broken pieces on small controls and a reflection fades out smoothly where it ends.
- Confine `LiquidPrismStyle.reflection` to the rim: a band at most 4 points wide, or a quarter of the short side on smaller surfaces. The broad reflection lobe that reached up to 24 points into a surface is removed, so no glass reflects across its interior. The built-in regular and clear recipes are unchanged.
- On vertical-rail layouts (iPhone Duo), an automatic scaffold bar with an inline title, no `trailing`, large title or header, and outside a sheet now hides on scroll down and returns at the top. Bars that reveal a title on scroll keep it; an explicit `minimizationBehavior` still wins.
- Add `enabled`, `onLongPress`, `isLoading`, `autoLoading`, `loadingIndicator`, `destructive`, `tintColor`, `trailingIcon` and `semanticLabel` to `LiquidPrismButton`, with a built-in activity indicator and `GlassButtonStyle.loadingIndicator`. `LiquidPrismPressable` takes `onLongPress`, and `GlassHapticComponent.button` reports a button's long press; an exhaustive `switch` over `GlassHapticComponent` needs the new case. A button's foreground now resolves as its own `foregroundColor` or local `style`, then `destructive`, then the theme's button style, so a local `textStyle` colour beats a theme button foreground.
- Fade a scaffold's bottom scroll edge with its bottom bar's height, so a bar kept mounted while collapsed draws no edge at zero height.
- Center automatic inline titles on vertical-rail layouts when the page has no trailing actions; titles keep leading alignment beside them.

## 0.13.0

- Add HDR lighting for light glass on supported iOS displays. `LiquidPrism.preload()` enables it automatically and `preload(enableHDR: false)` keeps the SDR path. Regular glass lifts its face to about 1.07× white with a rim reaching about 1.3× at the poles and along flat edges; clear glass lifts its face to about 1.19×. Measured against native Liquid Glass in the same HDR capture on device. The rim stays lit under Control Center, as native's does.
- Add `shadow: false` to `LiquidPrism` and `LiquidPrismThemeData` to remove a surface's exterior and inset material shadows while keeping its rims.
- Plain clear surfaces no longer cast a material shadow, matching native's captured inputs. Clear buttons and tab bars keep theirs.
- Keep the rim lens on small plain regular surfaces. It now fades out only below 16 points, to none at 10, where 0.11.0 removed it at 48 points; native 44-point circles and capsules bend their backdrop.
- Stop the native regular and clear recipes from drawing a broad reflection of nearby content, which showed labels above a surface as streaks.
- Restore activity badges to the full native badge height while preserving their corner placement and materialization.

- Lay out title logos at their declared slot size, preserving their corner geometry while moving between avatar and inline positions.
- Match inline glass-title capsules to bar icon-button heights, fitting default text/leading insets around subtitles and honoring custom control heights and larger text.

## 0.12.0

- Compose scaffold and sliver subtitles inside glass title capsules, with inline avatar support through the existing leading slot and full text-scaled height.
- Retain toolbar refraction on compact title pills. Keep title glass, borders, logos and text coordinated during reveals without isolating their live backdrop. Omit the top edge blur for glass titles and action-only bars; lead ordinary titles on vertical rails.
- Materialize toolbar groups once with an unclipped contour while their layout extent changes, and use a restrained 280 ms entry/exit with a 4-point content blur.
- Fade toolbar badges with their group and item materialization. Draw smaller activity dots with consistent corner placement across RTL and vertical toolbars. Keep long toolbar counts inside their trailing safe edge and tab/sidebar badge centers stable at larger text sizes.

## 0.11.0

0.10.0 was never tagged; its changes ship in this release.

- Match regular glass to native Liquid Glass measured on device at every Liquid Glass setting: a sharp backdrop under a lighten/darken-blended blur fill, size-dependent base blur and dark bleed on surfaces taller than 64 points, the native white rim highlight and dark edge line, and rims that mirror nearby content. Plain regular surfaces shorter than 64 points fade their default rim lens out, to none at 48 points, as measured; bars, buttons and fields keep their lens, and an explicit `refraction` is used as given. The selected tab pill keeps its 2-point blur over regular bars. Explicit blur and optics still override the device curve.

- Cut the GPU cost of regular and clear glass. The wide blur fill is now blurred once per frame for all the glass that shares a backdrop and blended inside each surface's own pass, replacing three or four backdrop layers per surface; dark glass takes its bleed from the same blur. Glass painted one after another shares that blur without a `LiquidPrismGroup`. Measured on an M5 Mac, seven free-standing regular surfaces cost about 1.6 ms of GPU time per frame, down from 6.2 ms, and scaffold chrome 1.3 ms, down from 2.8 ms. Off-screen glass skips its backdrop passes. Glass now fades in by the fill's opacity where its blur radius grew before.

- Let Studio use device-derived regular glass until optics are explicitly adjusted; material selector controls inherit the app material.

- Show refresh below compact and accessory-only headers: the circle scales and fades into the opened gap, which stays clear while refreshing. Keep balanced clearance above and below the resting circle, independent of the pull threshold. Expanded headings and action-only chrome retain the island/top-edge effect.

- Let automatic inline titles use the leading edge when trailing controls crowd the centered position, in both scaffold and sliver bars. Preserve explicit alignment, RTL and centered glass title capsules.

- Draw the detached refresh drop with native circle antialiasing and add a thin translucent white contour around the emerging drop and detached circle in dark appearance.
- Preserve the full blended contour during early pulls from the top edge on devices without a Dynamic Island.
- Add a light release haptic when an armed pull starts refreshing, routed through `GlassHaptics` as `refreshReleased`. Programmatic refreshes do not emit it. Exhaustive `GlassHapticKind` switches must handle the new event.

- Add `tool/gpu_bench/`, a GPU benchmark that runs on a Mac without a device.

## 0.9.0

- Add `LiquidPrismRefreshController` and `LiquidPrismScaffold.refreshController`: `refresh()` starts the scaffold's refresh from code with the same indicator as a released pull, joins one that is already running, and `isRefreshing` reports it.

- Route pull-to-refresh haptics through the theme's `GlassHaptics` hook, as `GlassHapticComponent.refresh` events of kind `refreshPulled`, `refreshArmed`, `refreshSucceeded` and `refreshFailed`. An app can now silence or reroute them. These are new enum values: an exhaustive `switch` over either enum needs the new cases.

- Let a refresh report failure: an `onRefresh` future that completes with `false`, or throws, now ends without the check and success haptic. A callback that returns a `Future<bool>` meaning something else should stop returning it.

- Keep the page's state when `onRefresh` switches between null and a callback. The scaffold now always builds its scroll listeners and refresh layer, so scroll position, focus and the bar survive the change.

## 0.8.0

- Replace the scaffold's stock refresh control with a Liquid Prism one. `onRefresh` now draws a black drop out of the Dynamic Island, out of the notch on iPhones that have one, or out of the top edge elsewhere. It holds a ring that fills from the top, pinches off into a circle once a release will refresh, spins level with the bar's controls, and merges back after a check. Haptics mark the drop leaving, the pinch-off and the completion.

- `onRefresh` now works with `body` as well as `slivers`, and no longer holds the content down while refreshing.

- Move the scaffold's large title down with the content when the page is pulled past its top, as a native large title does.

- Add `LiquidPrismSystemChrome.dynamicIsland`, the island's frame in the Flutter view (private UIKit API where available, estimated from the safe area otherwise).

- Add pull to refresh to the consumer agent skill and the component guide.

## 0.7.4

- Remove the default grey fill behind held toolbar actions; retain glass press motion and explicit `pressedColor` overrides.

- Ignore duplicate status-bar notifications during app touches so iPhone Duo title/action taps do not also scroll the page to the top. Genuine system taps keep working.

- Improve light regular-glass rim contrast over bright backgrounds by matching the slightly darker native face while preserving white highlights.

## 0.7.3

- Add a portable consumer agent skill and integration guide for adaptive scaffolds, scroll edges, component defaults and verification.

- Match native large-title exit behavior: fade without the compact title’s blur, in both scaffold and sliver app bars.

- Expand Scaffold Lab with navigation and scaffold style overrides, title compositions, dock placement, standalone app-bar and body previews, and reset controls.
- Animate title avatar compositions and scaffold header height with spring motion, respecting Reduce Motion and interrupted transitions.
- Let the Conversation showcase cycle through above-avatar, inline-avatar, and title-only layouts.

## 0.7.2

- Add `LiquidPrismScaffold.contentInsetsOf` so external overlays can align with
  the same safe area and side rail as scaffold titles and content.
- Keep Scaffold Lab glass aligned while sheets cover or reveal the page, using
  plain covered-page transforms with Cupertino drag and scroll coordination.

## 0.7.1

- Suppress the outgoing header edge on initial downward scroll. Reveal the
  compact title and its edge during actual upward restoration; scroll-away
  expanded headings do not build a compact title. Accessories retain their edge.
- Keep scaffold bottom-bar edges soft, or off when scroll edges are disabled,
  even when the top edge uses the hard variant.

- Regroup action-only toolbars without replaying entry/exit animations;
  genuinely added and removed actions retain their transitions.

- Keep side-rail controls fixed when the navigation title minimizes, and retain
  stable content insets by default so header hide/reveal does not double scroll.
  Explicit enabled safe-area adjustment still follows the bar.

- Keep centered navigation titles aligned with the content area beside corner
  status regions, and keep crowded interactive titles usable. Sheets no longer
  reserve horizontal space for the window status bar above them.
- Preserve rounded ancestor clips around scroll-edge blur, haze and fade when
  backdrop filters restore their clip state, including moving sheet surfaces.
- Keep accessory rows visible and interactive while scaffold and sliver titles
  and controls minimize. Retain the accessory's scroll edge and content clearance.
- Add sticky, scroll-away and reveal-on-scroll-up modes to Scaffold Lab, including
  the full set of lab controls when presented in a sheet.

## 0.7.0

- Breaking: replace untyped scaffold/sliver `actions` and nested toolbar `groups`
  with typed `toolbar`/`content`: text or icon actions, native menus, custom
  widgets, explicit groups, fixed/flexible spacers and positional placements.
- Keep visible title widgets interactive. Add independent inline/expanded title
  alignment and SwiftUI-style whole-bar minimization/restoration and inset control.
  Match measured large-title fade timing and separate inline reveal/hide profiles.
  Center inline titles by default, use Cupertino title fonts, and match standard
  navigation content clearance to 10 points.
- Add navigation control-row height, directional content padding
  and expanded-title extent. Add scaffold dock margins, alignment and maximum
  widths, plus top, bottom, leading and trailing tab docks.
- Breaking: rename `GlassButtonAppearance` to `GlassButtonStyle`, button variants
  to `GlassButtonVariant.regular`/`.prominent` and `buttonStyle` to `variant`.
  Text buttons generate their label; add icon/label arrangements, native control
  sizes, intrinsic/fill sizing, visual bounds and borrowed focus/cursor control.
- Breaking: standardize search styling on `style: GlassSearchStyle(...)` and
  direct typography on `textStyle:`.
- Breaking: replace tab `expanded` with `GlassTabBarSizing.compact`/`.fill` and
  remove obsolete navigation `revealCurve` (use `revealSpring`). Vertical tabs
  honor explicit label behavior. Compact sizing remains the default.
- Avoid rebuilding scroll edges during viewport layout when the keyboard or
  dock geometry changes.
- Add a runnable composition example and [0.7 migration guide](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/releases/0.7.md).
  Native rendering, shader packets and controlled-input contracts are preserved.

- Match native Liquid Glass defaults more closely: setting-dependent regular
  frost, dark face grading and gray fill, regular rim lighting and standalone
  shadow strength. Explicit blur and optical overrides retain precedence.
- Match native large-button typography and spacing, semantic button tint,
  grouped-background tab accents, disabled prominent buttons and dark disabled
  segmented selections. Dark resting selections use a translucent gray fill and
  white text that adapt to the backdrop. Correct showcase separator alpha.
- Add reproducible SwiftUI/Flutter material and control-state comparisons, with
  captured native inputs documented separately from renderer fits.

## 0.6.0

- The held slider's shadow in light appearance matches native over white:
  it was about twice as dark and darkest right at the lens. The light held
  slider drops the contact shadow and uses fainter layers fitted to a native
  capture; dark appearance is unchanged.

- The iOS plugin reports the device's Liquid Glass setting (iOS 27's
  Settings > Appearance > Liquid Glass slider, UIKit's glass tint amount) as
  `LiquidPrismSystemChrome.deviceGlassTintAmount`, and Reduce Transparency as
  `LiquidPrismSystemChrome.reduceTransparency`, updating when either changes.
  The tint amount uses private UIKit API looked up at runtime under names
  assembled from fragments; it is null where iOS has no such setting, so
  earlier versions are unaffected. Reduce Transparency is public on every
  version.

- Regular and clear glass follow the device's Liquid Glass setting, live:
  below iOS's default the frost becomes the native blur fill (the blurred
  backdrop over the sharp one with normal and lighten blends at the measured
  opacities) and the white face fill thins, so glass shows more of the
  backdrop; above it the face whitens and clear glass frosts. At the default
  glass looks as before. `LiquidPrismThemeData.glassTint` fixes the amount;
  an explicit `blur` or `optics` keeps a plain frost.

- Regular glass rims read on white as native ones do: a full-white band
  inside the dark line at the top and bottom. Regular glass now draws the
  vertical key/fill highlight with the matrix iOS 27.2 uses for it, instead of
  a diagonal top-left lobe, and the inner ring shadow is drawn in the optical
  pass under that highlight. Clear glass's dark line is lighter, matching the
  measured −0.3 bias.

- Light regular glass keeps its face off-white, as native does. Its face now
  follows native glass measured over flat greys: over a light backdrop it is
  slightly off-white (254 over white, 249 over the grouped background), so the
  rim's white band shows, and over mid and dark greys it is up to 3 levels
  brighter than before. This replaces an earlier brightness cap that made
  glass over white too dark.

- `LiquidPrismThemeData.refraction` sets the rim refraction of every glass
  surface that uses its material's optics, as `blur` sets their frost, keeping
  the rest of each recipe. The showcase's Studio gains a Whole app switch that
  applies its Frost and Refraction to every screen.

- On iOS, a scaffold `bottomBar` without a tab bar sits on the tab bar's line,
  21 points above the screen's edge, inside the home indicator's inset as
  native bottom glass does (a bottom search field rests 28 points up), instead
  of above the 34-point inset. Above a tab bar or the keyboard it is unchanged.

- In the iPhone Duo rail layout the scaffold's top bar row is 48 points, the
  height of the rail's circles, so top bar controls and titles sit on native's
  line (a SwiftUI text button there is 48.3 points from the 24-point margin).

- `LiquidPrismButton`'s standard and menu text buttons default to 14 points of
  vertical padding instead of 15, so a 17-point label is 48 points tall, the
  height of a SwiftUI bar text button (Invite measured 48.3 on iPhone Duo) and
  of the package's icon buttons. Pass `padding` to keep the old size.

- `LiquidPrismTitle` puts a navigation title in a glass capsule, with an
  optional `leading` inside it (a small avatar) and an optional `avatar`
  above it that the capsule tucks under, as SwiftUI chat screens do;
  `onPressed` makes it a button. The scaffold grows its bar to fit while the
  leading control and actions keep their row. Geometry is configurable with
  `GlassTitleStyle`, locally or in `GlassNavigationBarStyle.titleCapsule`.
- On iPhone Duo, a `trailing` widget such as a glass text button ends at the
  content's edge beside the rail, as measured, instead of 16 points in.

- On iPhone Duo, `LiquidPrismScaffold` moves `leading` (the back button)
  into the vertical rail with the actions: at the top of the column, under
  the status bar, the actions 12 points below it, as native apps do. It no
  longer keeps a top bar row to itself there. With horizontal bars nothing
  changes.

- In dark appearance the held tab pill's selected copy keeps the lighter
  resting tint (native measured 48, 192, 248 for system blue) instead of the
  plain accent, and the glyph fringe fills missed channels with the dark
  housing's grey rather than black, so icons no longer turn dark blue with
  navy fringes.

- Icons and labels under the held tab pill's rim bend like native: the
  lens's −17.5 content-wrapper displacement now runs before the −14
  ContentLensing pass over the same 11.2-point field, so glyphs near the rim
  stretch smoothly into it instead of folding back as mirrored copies.

- Glass inside a `LiquidPrismGroup` or `LiquidPrismScaffold` now sits on top of
  scroll edge effects and edge blurs, refracting the blurred, faded content as
  SwiftUI glass does. The effects are no longer cut out of the glass, which
  had made it read more see-through over blurred content; each effect takes its
  own two backdrop captures again.

- The held tab pill magnifies its selected icons and labels 1.16× about each
  item, native's held selected item source transform, scaled with the lift.

- The held tab pill tints its selected icons and labels with the plain accent,
  as native does (system blue 0, 136, 255), instead of the darker resting
  selection color; the color follows the lift.

- Icons and labels under the held tab pill's rim fringe like native: red and
  blue sit about 2.7 points apart (they were under 0.9) in amber and azure
  bands, and the fringe reaches about 14 points in, where it stopped at 4.8.
  The fringe scales with the pill's height, so the segmented selection's
  labels fringe at about 0.6 of the tab's. Where a shifted channel misses the
  glyph it now shows the bar's tone instead of painting the other channels
  near black.

- Lifted switch, segmented and tab lenses bend the backdrop at their rim as
  strongly as native: each takes its own native rim refraction (switch 11.5
  over 6.9 points, segmented 8.8 over 7.04, tab pill 10.5 over 7, like the
  slider's 11.1 over 6.66), where they reused the underlay's 9-point
  displacement over a fitted 12-point band. The broad underlay minification
  is now a separate shader input, at native strength (9 points for every
  minifying lens, where small lenses used less), and is read after the rim
  refracts, so it no longer cancels the rim's bend at the edge. A custom
  `rimRefraction` no longer changes it; explicit `optics` still drive both.

- Tabs seen through the held or moving tab pill now show their selected icon
  and semibold label, as native does, instead of their unselected icon
  recolored. Outside the pill every tab, including the committed one, shows its
  unselected state until release.

## 0.5.4

- Cheaper optical glass shader: a moment-matched footprint pair replaces most
  four-tap integrations of compressed rim samples, reflection taps are placed
  in backdrop pixels once, and the highlight and absorption arithmetic is
  simplified. Output stays within 2/255 of 0.5.3.
- Cheaper scroll-edge blur pass (about 15% less fragment time on the default
  strips) and tab foreground lens (about half, skipping the contour search
  outside the pill's box), with no visible change.
- The scroll edge haze no longer blurs the whole screen every frame. It was a
  blur composed under a mask shader, and Impeller limits only the outermost
  backdrop filter to its clip, so the inner blur ran over the full capture.
  The haze is now a plain blur clipped to the strips, weighted by a `dstIn`
  gradient child; captures match the previous output within 1/255. The
  `edge_haze.frag` shader asset is removed.
- Resting switch, slider and segmented-control thumbs no longer add a
  backdrop pass: at lift 0 every optic is zero and the white fill covers the
  lens, so the thumb paints only its fill until it is held. Custom lens
  optics or frost, a presence fade and the tab pill keep the glass.
- Scrolling under `LiquidPrismScaffold` and a pinned `LiquidPrismSliverAppBar`
  no longer repaints the bars every frame once the title has settled and the
  scroll edge is at full strength.
- Glass springs stop once their remaining motion is under a quarter of a
  physical pixel and half an 8-bit color step, instead of ticking for another
  0.3-0.4 s.

## 0.5.3

- The `leading` slot of `LiquidPrismScaffold` and `LiquidPrismSliverAppBar`
  is now bounded by the actions and `trailing` (12 points before them), so a
  wide leading widget, such as a menu trigger with a long label, ellipsizes
  instead of running under them.
- An inline title taller than the bar's row (two lines at a large text size,
  say) now scales down to fit the row instead of overflowing it.

## 0.5.2

- Fix the action capsules jumping to the middle of the screen while a new
  capsule grew in (an empty group gaining an item): the entering group now
  keeps the bar's height instead of filling the height the bar offers.

## 0.5.1

- Content now starts 16 points below the bar's controls, matching the
  16-point side margins (`LiquidPrismScaffold.topBarClearance`; native keeps
  14). Under a large title it still starts at the end of the title's row.

## 0.5.0

- Pinned `SliverPersistentHeader`s in `LiquidPrismScaffold.slivers` now pin
  below the bar, as documented, instead of behind it: the bar's inset is a
  pinned sliver, so a page's sticky tabs stack beneath the controls while
  content still scrolls under the bar.
- Add `trailing` to `LiquidPrismScaffold` and `LiquidPrismSliverAppBar`: a
  widget of your own before the action capsules, such as a status pill.
- Turning `scrollEdge` on after a page appears (say, once its entering
  transition settles) now fades the edge effects in, blur and fade together,
  over 0.9 s (`LiquidPrismScaffold.scrollEdgeFadeDuration`), instead of
  showing them at once; turning it off fades them out.

## 0.4.0

- Fix a second hoisted edge effect (a bottom bar's under a top bar's) being
  blurred only vertically: every effect's horizontal pass now runs before the
  vertical passes that share the group's capture.
- The large title sits 10 points lower, in its row below the bar frame, as
  measured on iOS 27 (it crowded the controls); content starts directly
  below that row. With a subtitle the title sits 3 points lower still.
- Fix the hard scroll edge's hairline, which had no width and never drew.
- The hard hairline is white at 10% in dark appearance, as measured
  (`GlassScrollEdgeStyle.darkHairlineColor`, `hairlineColorFor`).
- With actions in the bar, the inline title (and subtitle) now leads, after
  the leading control, in the scaffold and the sliver bar; without actions it
  still centres.
- The title swap now runs on springs: the inline title rises into place with
  a little bounce (`GlassNavigationBarStyle.revealSpring`, default
  `titleSpring`); `revealCurve` is deprecated.
- Add `subtitle` to `LiquidPrismScaffold` and `LiquidPrismSliverAppBar`, as
  measured from SwiftUI's `navigationSubtitle`: a 15-point title over a
  12-point secondary subtitle inline, an 11-point subtitle under a large
  title. Add `sheet: true` for bars in a sheet: controls 16 points below the
  sheet's top, with no status bar inset.
- In the scaffold and sliver bar, a hard edge now ends at the bar frame, 10 points below the
  controls, with its hairline there, as measured.
- Add `LiquidPrismScaffold.header`: content at the top of `slivers` that
  scrolls away under the bar, after which the inline title swaps in, as after
  a large title.
- Scroll a `slivers` page back to the top when its tab is tapped again
  (`LiquidPrismTabReselection`, also available to listen to) and, on iOS,
  when the status bar is tapped, so a page needs no Material `Scaffold`.
- Titles now focus in and out through a blur as they fade, as native soft
  bars do.
- Let `LiquidPrismScaffold` build the page's scroll view: `slivers:` in place
  of `body` pads the content below the bar, large title and accessory and
  above the tab bar, bottom bar and keyboard, follows its scroll and dismisses
  the keyboard on drag. `onRefresh` adds native pull to refresh below the bar;
  `scrollController` hands a page its controller.
- Add `LiquidPrismScaffold.bottomBar`: a bar pinned above the home indicator,
  tab bar or keyboard that pads the body, with a bottom scroll edge effect in
  the same glass group as the top one (one set of captures for both).
- Add `LiquidPrismScaffold.scrollDepth` so pages whose lists sit inside a tab
  view drive the bar from the visible list.
- Fix list content moving twice as fast as the finger while a large title
  collapsed: the body keeps the expanded bar's inset.
- Add `LiquidPrismSliverAppBar`, a pinned navigation bar for a
  `CustomScrollView` laid out as the scaffold's top bar: implied back
  button, inline and large titles with the measured collapse, `actions`
  (items or lists of items), an accessory row and the scroll edge effect.
  Its glass and edge effect share one glass group, so the controls refract
  the content before the effect blurs and fades it.
- Toolbar items entering or leaving now hold their final size and place:
  only their slot grows or shrinks (so the capsule resizes and neighbours
  slide), while the item blurs and fades, pinned to the side of the group
  its parent holds still. They no longer slide, scale or crop.
- Glass content now blurs as well as fades whenever glass enters or leaves,
  including Reduce Motion and presences that do not grow the lens (such as
  the search field's cancel action), as iOS does.
- Add `LiquidPrismSearchField.cancelVisibility` (and
  `GlassSearchStyle.cancelVisibility`): `GlassSearchCancelVisibility.always`
  keeps the cancel action visible and tappable while the field is unfocused,
  for a full-screen search whose cancel closes it. The default stays
  `focused`.

## 0.3.0

- Let `LiquidPrismScaffold.actions` hold several trailing capsules: each
  element is a `GlassToolbarItem` or a list of them (`[[filter], [share,
  more]]`), laid out as `LiquidPrismToolbar`. A flat list is still one
  capsule.
- Draw regular glass's thin dark outline all the way round in light
  appearance, as iOS 27 does: the top and bottom now keep about 30% of the
  ends' strength instead of fading out, so the white rim reads against it.
- Fix glass over a scroll edge effect refracting the blurred, faded content.
  The effect's clip walk to its group started at its own content layer and
  never hoisted, and neighbouring members (a bar button above a search-field
  accessory) left each other unshared through their reflection reach. They
  now share the pre-effect captures unless their glass overlaps, and their
  shadows paint over the effect rather than under it.
- Add tab `onLongPressed` using Flutter's long-press timeout, with cancellation,
  selection suppression, accessibility and feedback through the existing owner.
- Add theme `GlassHaptics` event routing for tabs/sidebar, switch and slider;
  per-component haptics flags remain authoritative. Native fallbacks are retained.
- Consume the scaffold body's bottom keyboard viewInset when folded into padding;
  `resizeToAvoidBottomInset: false` delegates avoidance to descendants.
- Add opt-in segmented `fitLabels` sizing and label padding (10 points a side,
  measured from a fixed-size iOS 27 Picker); fixed sizing stays default. Text scaling grows fitted slots and track height.
- Add badges to tabs and toolbar items (`GlassBadge.count`, `.text`, `.dot`)
  with accessible values and theme/local colour and typography. Geometry and
  type are measured on iOS 27: an 18.33-point capsule (18 on toolbar items),
  12-point medium white text, 4 points of padding, counts never shortened
  unless `overflow` is set.
- Add scaffold inline and large titles with a themed `GlassNavigationBarStyle`,
  measured on iOS 27: 17-point semibold inline title, 34-point bold large title
  in a 52-point row that scrolls with the content, then a timed swap (large out
  in 0.18 s, inline in over 0.53 s rising 15 points). Native icon-only tab bars
  keep the 86-point pitch, so that default is unchanged.
  See `doc/package_features_spec.md`.
- Add a lift-scaled chromatic fringe along held segmented/tab selection rims,
  including labels/icons. `GlassLensStyle.chromaticAberration` controls the
  full-lift red–blue split (3.5 points for segments/tabs, 0 for switches/sliders);
  `chromaticBand` controls depth (4.8 points). Explicit zero disables the fringe.
  Tab `rimRefraction` now scales this fringe and the preserved bright glint;
  its old radial rim split is replaced. Switch/slider generic dispersion stays
  unchanged. The foreground shader effect packet grows from vec2 to vec4.
  Labels take a quarter of the split, blended half with the plain glyph.

- Bend the segmented control's labels near the held selection's rim, as iOS 27
  does, with the tab bar's foreground lens filter. It applies only while the
  selection is lifted. New `GlassSegmentedStyle` fields `refractContent`,
  `contentRefraction` and `contentDepth` (defaults true, 14, 11.2) tune or
  disable it. No shader change.
- Make the held slider knob read like native, especially in dark mode. Its lens
  now uses the slider's measured glassBackground inputs (rim 6.66 points with
  11.1 points of refraction, face black .1) and keeps its measured contact
  shadow while lifted, with the measured ring geometry; rim light (1.0) and the
  ambient/ring opacities (.12/.2) are fitted to SwiftUI captures. New
  `GlassLensStyle` fields `rimWidth`, `rimRefraction`, `rimLight`, `faceBlack`
  and `heldContactShadow` tune this per component; switches, segmented controls
  and tab pills keep their current look by default. No shader change.
- Play a light impact on iOS when a slider drag, tap, key or accessibility step
  reaches its minimum or maximum, once per arrival and only when the parent
  accepts the value. External updates, cancellation and rejected values are
  silent. `LiquidPrismSlider.haptics` and `GlassSliderStyle.haptics` (default
  on) turn it off.
- Add scroll edge effects and progressive edge blurs. `LiquidPrismEdgeBlur`
  blurs and fades up to two opposite edges of its child per pixel along the
  smootherstep `GlassEdgeFade.curve`, as backdrop passes of a new
  `edge_blur.frag` that pairs its Gaussian taps into bilinear reads and derives
  the weights incrementally, so a 4-point strip costs 37 texture reads per pass
  instead of 73. `LiquidPrismScrollEdge` is a bar's effect driven by scroll
  progress; `LiquidPrismScrollFade` springs a scrollable's edges in and out;
  `GlassScrollEdgeStyle` themes them. `LiquidPrismScaffold` draws the effect
  under its top bar while the body is scrolled (`scrollEdge: false` opts out).
- Let edge effects join a glass group's shared captures. Inside a
  `LiquidPrismGroup` or the scaffold, the effect's passes are hoisted with the
  members' frost, cut out of their contours, and the members' optical passes
  read a capture taken before the fade and finished blur: glass over a scroll
  edge refracts the unblurred content beneath it, as native bar buttons do,
  and a bar's effect and capsules cost two captures together instead of two
  each. Plain clips (a viewport, an app bar's toolbar clip) between a member
  and its group no longer keep it out of the shared capture; the hoisted shadow
  and frost are clipped the same way.
- Measure iOS 27's scroll edge effect and build the defaults from it
  (`doc/native_scroll_edge_spec.md`, probe under `tool/native_scroll_edge_probe`).
  The native effect is a 16-point blur at half opacity under a light 1.5-point
  variable blur and a half fade, masked by a smoothstep; `GlassFadeCurve` is
  now smoothstep, `GlassEdgeBlur` gains `haze`, `hazeOpacity`, `hazePlateau`,
  `floor` and `fadeFloor`, and the defaults become sigma 1.5, falloff 98,
  reach 50 and a 16-point haze at half opacity. The old 4-point blur and
  smootherstep were fitted by eye and read harder than native.
- Measure the native dark appearance too: the same masks and radii, a 0.6
  haze and a fade of about 0.58 toward black; the package keeps 0.5 for both
  appearances. The haze shader divides the engine's blur by its coverage so
  the effect does not darken toward the screen's edge. The showcase drops the
  opaque gradient it used to paint over the top of every page, which ran to
  solid background above the Dynamic Island and read as the effect fading out
  before the edge.
- Add `GlassScrollEdgeVariant.hard`, the effect under a bar with a background:
  no reach past the bar, a 2-point blur keeping a quarter of its strength to
  the edge, the fade and haze held flat, and a one-pixel 10% black hairline.
  `LiquidPrismScaffold.accessory` adds a row of tabs or controls below the top
  bar inside the effect and the body's padding.
- Imply a leading control in `LiquidPrismScaffold`: when its route can pop
  and `leading` is null, a `LiquidPrismBackButton` draws a back chevron, or a
  close mark on a fullscreen dialog, and pops the route.
  `automaticallyImplyLeading: false` opts out. The button is public; its back
  glyph is shifted half a point toward its tip so it reads centred in the
  circle. An app sets its own glyphs once through `GlassToolbarStyle.backIcon`
  and `closeIcon` in the theme, which the implied button uses too;
  `backIconShift` and `backIconMirrors` (false for a glyph that draws the same
  in both directions) tune the shift. The body now keeps 14 points clear below the
  top bar's capsules (`LiquidPrismScaffold.topBarClearance`), as the measured
  iPhone Duo content safe area does.
- Animate toolbar items. `LiquidPrismToolbarGroup` materializes items in and
  out as `items` changes, resizing the capsule, and takes an empty list, which
  materializes the capsule away. New `LiquidPrismToolbar` lays several groups
  out with a gap and collapses empty ones, so every group a bar can show is
  declared once. `GlassToolbarStyle` gains `itemTransition`,
  `itemTransitionStyle` and `groupSpacing`.
- Cut backdrop pass breaks for grouped glass: shared members' shadows and frost
  passes are painted ahead of the first shared optical pass, so a group of
  frosted surfaces costs two backdrop captures instead of two per surface.
  `LiquidPrismScaffold` now groups its leading control, actions and tab bar.
- Skip the tab bar's separate 2-point selection blur pass when the housing is
  frosted at 3 points or more; `GlassTabBarStyle.selectionBlur` still forces it.
- Trim the optical shader: an interior fast path past every inward band, a
  two-tap rim reflection and two-tap broad lobe, major-axis-only footprint
  integration, and reflection reads ending where they can no longer move a
  channel by two 8-bit steps. Measured on the isolated Metal optical pass: 7–9%
  less GPU time for capsule bars and 15–17% for panels, with buttons inside the
  harness's scheduling noise.
- Fix unreliable drags on the tab bar, slider, switch and segmented control.
  Their axis-locked drag recognizers lost diagonal drags to an enclosing
  scroll view, needed 18 points of along-axis travel, and a held slider or
  segment cancelled its own drag when a slightly diagonal move rejected the
  tap recognizer first. Each control now has one recognizer that claims a
  touch on its thumb or selection (all of a switch or tab bar) on contact and
  drags at any angle past the touch slop, so flicks work without a hold.
- Holding an inactive part now does what iOS 27 does (measured with the
  native control probe): a held slider track lifts and moves nothing, and a
  held unselected segment dims its label to .4 while the selection stays put,
  then travels there, lifted, on release. A drag from an unselected segment
  moves that highlight. Mostly vertical drags from these parts scroll an
  enclosing list. Track taps and track drags keep their behavior. Controls no
  longer expose no-op scroll semantics actions from their drag detector.
- Fix the held tab pill's double rim and lighter patch. The touch glow under
  the pill was clipped to the housing's resting contour while the housing
  expands by `1 + 14.14 / width` on contact, so the glow ended in a hard edge
  about 7 points inside the expanded housing's ends: a second capsule with a
  lighter patch inside it, which the pill's underlay minification then pulled
  into concentric rims near its edge. The glow is now clipped to the housing as
  drawn. This predates the shared-capture change and is not caused by it.
- Add `GlassTabBarStyle.rimRefraction` (0–2, default 1, 0 turns it off): the
  held tab pill splits its view of the housing per color channel and adds a
  bright glint just inside its contour, so the pill reads as a refracting rim
  on a dark housing instead of nearly disappearing. Only the tab bar's pill
  uses it; buttons, toolbars, switches, sliders and segments are unchanged.
  The values are fitted by eye to an iOS 27 dark capture, not recovered from
  the native operator.

## 0.2.1

- Lay out a `LiquidPrismToolbarGroup` with a single item as a circle, as iOS
  draws a lone bar button: 44 × 44 in a navigation bar and 48 × 48 in a bottom
  toolbar or rail, following custom heights and insets. A navigation group was
  a 46 × 44 capsule. An explicit `GlassToolbarItem.width` is still honored, so
  a wider item stays a capsule; groups of several items are unchanged.

- Let apps host their own autocomplete on `LiquidPrismSearchField`:
  `fieldBuilder` wraps the glass capsule as an overlay anchor, `groupId` and
  `onTapOutside` share the editor's tap region, `onFocusChange` reports focus
  transitions, and `suffixBuilder` keeps or replaces the clear action. The
  cancel action now belongs to the editor's tap region group.
- Add `GlassSearchStyle.padding` and `prefixPadding` for the editor and the
  default search icon.
- Measure the tab foreground lens's raster scale when the scene is composed,
  from the layers that composite it. An ancestor transform that animates
  beneath a repaint boundary, such as a page scaled behind a modal sheet, no
  longer leaves the held tab's glyph lens on a stale scale, and a
  `Transform(filterQuality: ...)` ancestor no longer distorts it.
- In debug builds, report once when glass sits under an ancestor that moves it
  after it is rasterized, such as `Transform(filterQuality: ...)`. Glass cannot
  align its refraction and rim there; remove the `filterQuality` (see
  [rendering](doc/rendering.md#ancestor-transforms)).
- Add `example/lib/transform_main.dart`, a fixture placing glass, a toolbar
  group and a tab bar on a page scaled as a sheet's covered page.

## 0.2.0

- Add `LiquidPrismScaffold` and `GlassChromePlacement`: floating glass chrome
  that moves into the iPhone Duo sensor-bar rail and follows window resizes.
  On iOS 27.1 it follows UIKit's `verticalBarEdge` and reserved regions,
  collapses rail actions into an overflow menu when space runs out, and
  exposes a partial fold as a display feature.
- Add `LiquidPrismSystemChrome`, `GlassSystemChrome` and
  `GlassReservedRegion`: UIKit's vertical bar edge and reserved regions for
  your own sheets, dialogs and bars, with the fold added to
  `MediaQuery.displayFeatures` app-wide. `LiquidPrismViewController` and
  `setVerticalBarBehavior` let an app opt out of the vertical bar.
- Add `GlassTabBarPlacement.sidebar` to `LiquidPrismScaffold`: the measured
  native sidebar at regular width, with a hide and show toggle. Report UIKit's
  size classes as `GlassSystemChrome.horizontalSizeClass` and
  `verticalSizeClass`.
- Match the native sidebar's glass material and its show and hide motion: the
  panel slides on a measured spring while content reflows beneath it, and the
  show toggle materializes in place. Hiding the sidebar no longer moves the tabs
  into the tab bar or rail, matching iOS.
- Add `LiquidPrismVisibility`, `LiquidPrismPresence`, `GlassTransition` and
  `GlassTransitionStyle`: glass materializes in and out from the live backdrop
  while its content fades and sharpens, with a theme-level `transition`.
- Animate the search field's cancel action: the field shortens while the
  button slides in from the trailing edge and fades, with `cancelSpring`.
- Keep tab labels steady under the pill while it is dragged or lifted.
- Reserve the rail strip when UIKit reports a vertical bar edge without an
  inset, as for an app on the left of Split View. The showcase reflows its
  sections into two columns around a bent fold.
- End the rail's tab bar above system UI at the rail's bottom (the closed
  iPhone Duo in landscape), and put top actions beside a status bar in a top
  corner (the unfolded iPhone Duo in portrait), as native bars do.
- Add `axis` to `LiquidPrismTabBar` and `LiquidPrismToolbarGroup` for the
  measured vertical rail layout.
- Present native menus in the Flutter view's own window and close them when
  it resizes.
- Rebuild the showcase with native large titles, grouped lists and content
  that scrolls under its glass chrome.

- Add reusable component appearance styles and shared lens defaults through
  `LiquidPrismThemeData`, with partial inheritance and typed `copyWith`/`merge`.
- Expose small-control springs, minimum lift, velocity deformation and decay
  through `GlassControlMotion` and `GlassSpring`.
- Add circular icon buttons, search editor options, typed input-phase callbacks,
  slider accessibility formatting and configurable tab foreground refraction.
- Preserve native geometry, motion, palette and controlled-value defaults.
- Add a runnable API example, component/style guides and agent implementation docs.

- Match the measured iOS 27 interaction motion: tab pills lift into a glass
  lens with bar and icon scaling, glide on touch, chase the finger through a
  spring and stretch with speed; buttons use the native press and release
  springs and glow timing. `GlassMotion` gains press and release bounce fields.
- Remove the former native glass-rendering plugin, platform views, and rendering-mode API. Popup menus use the separate UIKit bridge.
- Calibrate regular material colors against SwiftUI and share foreground/selection defaults across platforms.

- Fix the fallback circle border in non-square layouts.
- Simplify renderer dispatch and batch grouping without changing the public API.
- Document research, source projects and rendering limitations in dedicated guides; keep the README focused on usage.

## 0.1.0

- Introduce LiquidPrism surfaces, glass buttons, and controlled spring tab bars.
- Support Flutter-rendered Liquid Glass with customizable Impeller optics.
- Add app-wide appearance, tint, foreground, motion, and shape configuration.
- Support custom tab icons, optional labels, finger tracking, and independent pill blur.
- Include mobile example, regression tests, and CI build checks.
