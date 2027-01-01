# Changelog

## Unreleased

## 2.6.3

- Switching tabs leaves the tab you leave where you scrolled it, when the two tabs' bars have different heights. Since 2.6.2 it moved by the difference, so a paged feed came back between two pages.

## 2.6.2

- When the bar changes height while a page is scrolled, the page's content stays where it is on screen, as it does on iOS. This covers a title or subtitle the page shows or hides, an accessory, and a tab bar docked at the top. On an iPhone Duo beside its side rail, a page that showed a title only after its own header scrolled away used to jump about 60 points when that title came or went. At the top of the page the content still moves to stay below the bar, and it still rises with a search bar that moves up into the bar.

## 2.6.1

- Clear glass that merges with regular glass in one `PrismGroup` leaves the page around it untouched. The area beside it used to break into thin bright stripes under an edge blur or other glass over it, and in images made with `toImage`.

- `PrismSliverAppBar` lays its title out as `PrismScaffold` does in short windows and sheets. On a landscape iPhone a large title stays in the bar's row instead of opening the tall one, on a shut iPhone Duo held sideways the content starts 2 points higher, in a sheet beside a side rail the title has the regular size, and in a sheet on an upright open Duo it sits 4 points higher.

- `PrismTwoPane` keeps both panes on their sides of the fold when it is shorter than a vertical fold is wide, or narrower than a horizontal one is tall. Both panes used to vanish.

- With Reduce Motion on, a `PrismSearchBar` takes its place in the bar at once when tapped, and returns at once when cancelled. It used to slide there on a spring.

- Tapping the selected tab in the sidebar scrolls its page to the top and notifies `PrismTabReselection`, as it does in the tab bar. It used to do nothing.

- In right-to-left layouts, a tab bar whose shape has different leading and trailing corners clips its minimizing tabs and the glow under a held tab to the glass. Both used to follow the mirrored shape. With a `PrismShape.concentric` shape, the minimizing tabs now follow the container's corners too.

- A prominent toolbar button morphs with regular ones when pages change. As on iOS, a button that takes the place of another stays one piece of glass while its tint fades, and one that leaves or joins others merges into or splits from them. They used to fade over each other, which left a blurred copy behind.

- Pages draw no blur behind a bottom toolbar or `bottomBar` by default, as on iOS. Ask for it with `scrollEdgeStyle: PrismScrollEdgeStyle(variant: PrismScrollEdgeVariant.soft)`, or the theme's `scrollEdge`: do so where a bar holds text or filled buttons instead of glass.

- The soft bottom blur has the shape of iOS's own. It starts lower and builds up evenly to the window's edge, stays at the foot of the screen behind tall bars, and rises with the keyboard. It used to reuse the top bar's shape.

- The Tab key moves past a `PrismSearchField` to the next control. It used to get stuck, as focus went to the cancel button while that was hiding and came straight back. A cancel button or scopes that hide when the field loses focus are not Tab stops; ones that stay visible still are. It also skips toolbar items and `PrismVisibility` content while they animate away.

- `PrismSegmentedControl` keeps its labels centred on the track when it is given less height than its touch area. They used to sit slightly high.

## 2.6.0

- Add search suggestions to the tab bar's search field: `PrismTabBarSearch(suggestions: PrismSearchSuggestions(...))` floats a scrolling list on frosted Liquid Glass above or below the field, wherever there is more room, while the field is edited. Pass `items` you filter yourself, or use `PrismSearchSuggestions.load` to load them as the user types, with a pause between keystrokes, placeholders, further pages, errors with a retry, and late answers dropped. Rows have a title, subtitle, leading widget and trailing button; `rowBuilder` replaces a row and `PrismSearchSuggestions.custom` the whole content. Style it with `PrismSearchSuggestionsStyle` or `PrismThemeData.searchSuggestions`.

- Add the same `suggestions` to `PrismSearchField`. They open under the field, or above it when little room is left below, in the page's overlay. Tapping elsewhere ends editing.

- Add `PrismSearchBar`, a page's search field as in native apps: a plain fill under the large title that turns to Liquid Glass when it sticks at the top. Tapping it moves it up into the bar's place beside its cancel button, while the title and the bar's buttons fade away until the search is cancelled. Pass it as a scaffold's `accessory`. The large title shares its row with the bar's buttons, and the row scrolls off with the page, so the field sticks alone under the status bar; a page with a back button keeps the row. Set the plain fill with `PrismSearchStyle.restingColor`.

- Add `PrismSearchState`: a page under a scaffold with `tabBarSearch` can read whether search is open or edited, its text and where the field is, and can fill or close it.

- The tab bar's search field moves sideways gradually as the keyboard lifts it. It used to jump from its resting width to its raised one within a frame or two, most visibly on an open iPhone Duo.

- On an open iPhone Duo held upright, the tab circle beside an open search field sits at the window's edge, as in native apps, instead of where the centred bar began.

- Text in the tab bar's search field grows with the text size only as far as the field's height holds, as on iOS. Larger sizes used to overflow the field.

- `PrismLocalizations` has four more strings with English defaults: `searchSuggestionsLabel`, `fillSearchSuggestionButtonLabel`, `searchSuggestionsFailedMessage` and `retryButtonLabel`. Only a class that `implements` it, instead of extending it or `PrismDefaultLocalizations`, has to add them.

- A title that is taken away with nothing else in the bar leaves together with its row, in one frame. The row used to stay until the title had faded out, so what is under the bar, such as a search field that replaces the title, showed too low and then jumped up. A title beside bar buttons still fades.

- A held tab bends its icon and label out to the edge of the pill on every side. The refraction used to stop in a straight line where the pill reaches past the bar's content, most visibly at the top of the first tab on an iPhone Duo's side rail. Segmented controls are fixed too.

- Add tips, which point out a feature. `PrismTipAnchor` shows one on Liquid Glass beside any control: it grows out of its arrow, takes the side with room, keeps clear of the keyboard, the screen edges and a fold, and reports why it was dismissed. `PrismToolbarItem.tip` and `PrismTab.tip` do the same in bars, `PrismTipCard` puts a tip in the page, and `PrismTipSequence` shows several as a tour. Tips hold a title, message, image and actions, or your own content. Style them with `PrismTipStyle` or `PrismThemeData.tip`.

- Tooltips can point at their target with an arrow: `PrismTooltipStyle.showsArrow`, off by default.

- `PrismLocalizations.closeTipButtonLabel` names a tip's close button. Only a class that `implements` `PrismLocalizations` has to add it.

## 2.5.0

- Place the tab bar's search field and close button as iOS does in every window. Above the keyboard they are centred at a share of wide windows instead of a fixed width, stay on one side of a half-folded iPhone Duo, and stop at the camera area. Without the keyboard they sit at the end of the row, past the fold on an open Duo, instead of filling it. The close button is always at the field's trailing end, where a rail on the left used to pull it to the other side.

- Toolbars fold what does not fit into the More button everywhere, as iOS does. A horizontal top bar and the bottom toolbar used to run past their edges; now items fold from the end, by `PrismToolbarItem.overflow`, once the bar, the leading controls and a short title have no room. A crowded iPhone Duo rail folds its bottom items before its top ones, all into one More button, instead of hiding the top ones. A rail without tabs uses its whole length. In a scaffold's top toolbar the More button joins the last group's capsule.

- Bars are shorter in short windows, as on iOS: a landscape iPhone and a shut iPhone Duo held sideways. A landscape tab bar is 44 points tall with each label beside its icon, sits 38 points from the window's side edges and 20 from its bottom, and a large title stays in the navigation bar's row. The Duo's rail and its buttons are 44 points wide. Override the sizes with `PrismTabBarStyle`, `PrismToolbarStyle` and `PrismScaffoldStyle.tabBarMargin`.

- A tab bar with a search or prominent circle keeps the bar at the leading edge and the circle at the trailing one, whatever the number of tabs, instead of centring the two together. Two tabs no longer stretch to fill the room beside the circle.

- On an open iPhone Duo held sideways, a title without a requested alignment starts at the leading edge, as it does on a shut one and in native bars; set `titleAlignment: PrismTitleAlignment.center` to keep it centred.

- On an open iPhone Duo held upright, the top toolbar's items are 16 points apart and the bottom toolbar sits 24 points above the window's edge.

- A bottom tab bar is at most 400 points wide by default, as on an open iPhone Duo, where it was 440. Phones are unaffected; set `PrismScaffoldStyle.tabBarMaxWidth` for a wider one.

- Fix toolbar actions dipping up to 5 points and rising back during a page transition in a `MaterialApp` when only one of the two pages has actions on that side of the bar. They hold their height under any app's hero controller, including when another transition interrupts.

## 2.4.0

- The tab bar search field dismisses its keyboard when the user taps outside it or starts dragging a scroll view in the page, and the search tab stays selected. The tap dismisses when the finger lifts, so page content shown only while typing still receives it.

- Switching tabs in a `PrismScaffold` that hosts `tabs` replaces the page's part of the bar on one frame, as native tabs do, instead of animating from the previous tab's: the title no longer fades, drifts and blurs in or out, and the leading and trailing content, toolbar items, accessory and bottom bar no longer morph. Only the tab bar's selection moves. Each tab still keeps its own title collapse, scroll edge, hidden bar and minimized tab bar. On a tab's first selection the previous tab stays on screen for one more frame while the new page builds, instead of showing the previous tab's bar over the new page, and tabs whose root is not a scaffold keep the host's bar mounted between them.

## 2.3.0

- Held tab and segmented pills keep their face clear instead of darkening the content under them by up to 6%, as native's held pill does. The held slider knob keeps its light-appearance face.

- Held tab and segmented pills and the switch thumb cast a faint drop shadow (6%) under their ring while lifted, so the held pill stands off a white page.

- On HDR displays a held lens's top and bottom rim glows above page white where the content under it is near white, so it shows over white content while dark bars and content keep the regular rim, and a held lens keeps the HDR highlights it sees through itself, such as the tab bar's own rim, instead of clamping them to white.

- Read the on-screen keyboard from `PrismPlatform.keyboard` (also `PrismSystemChrome.keyboard`): a `PrismKeyboardInset` with the height in logical pixels, updated on every frame of the keyboard animation, and `settled` once it stops moving. It reads the window, so it reports the keyboard below a `PrismScaffold` that zeroes `MediaQuery.viewInsets`.

- Add `PrismScaffold.ensureVisible`, which scrolls a widget into view like `Scrollable.ensureVisible` but aligns it between the scaffold's top bars and its bottom bar, tab bar or keyboard instead of under them.

- Add `PrismScaffold.tabs` for one scaffold that hosts kept-alive tabs. The scaffold shows the page at the tab bar's `selectedIndex`, so the app or its router keeps the selection, and takes a router's branch navigators as they are. A page is built the first time its tab is selected and then kept offstage with its tickers and focus off. A `PrismScaffold` at a page's root hands its bar (title, toolbar, accessory, background, refresh, scroll controller and the rest of the page fields) to the host instead of drawing a second frame, and is an ordinary page outside a host. Switching tabs morphs the bar in place, restores each tab's scroll edge, title collapse, hidden bar and minimized tab bar on the frame it shows, keeps each refresh with its own tab (spinner back on return, haptic only while the tab shows), and sends tab reselection to the selected tab only.

- Add `PrismScrollSource` to choose which scroll view drives a `PrismScaffold`'s bar. Wrap each kept-alive page of an in-page tab view in a source and mark the showing one `active`: its scroll views drive the scroll edges, large title, hide on scroll, tab bar minimization and pull to refresh, counting `scrollDepth` from the source; inactive sources never move the bar; and a source that becomes active hands the bar its position without waiting for a scroll.

- Toolbar actions with a badge take part in route flights instead of keeping their whole toolbar sliding with the page. The badge rides with its item; a badge on one page only, or a different badge, fades out or in with the glyph swap.

- Fix `PrismScaffold` remounting its toolbars when they start or stop being able to fly, as when one scaffold hosts every tab and switches to a tab whose actions differ, so arriving and leaving items animate inside the bar instead of popping.

- Fix `PrismScaffold` keeping the previous scroll view's edge effects, hidden bar and collapsed large title after its `scrollController` changes until the new view scrolled. It takes the new view's position, or starts from the top with the bar shown when the new tab has no scroll view, and a minimized tab bar expands when the new view is at its top edge.

- Fix a refresh started before a tab switch carrying over to the new tab in a `PrismScaffold` that hosts every tab and gives each tab its own `PrismRefreshController`. When `refreshController` changes, the drop returns to rest at once and the page below the header stops being held down; the earlier refresh finishes without its success or failure haptic or any effect on the new tab, and the old controller reports `isRefreshing` false. A change of `scrollController` or `onRefresh` alone keeps a running refresh.

- An inline `title` and `subtitle` that appear or go away on a `PrismScaffold` without a large title or header use the title's reveal and hide motion instead of snapping.

## 2.2.0

- Page transitions clip the moving page to the device's display corners, with a soft card shadow and no shadow during the iOS edge back-swipe. Use `PrismPageTransitions.defaultTheme` or `PrismPageTransitions.theme(...)` in a Material app or router, `PrismPageRoute` and `PrismPage` in place of `CupertinoPageRoute` and `CupertinoPage`, and `PrismPageCornerClip` or `PrismRouteTransitionMixin` (in `primitives.dart`) for custom routes. `PrismPageCornerRadiusScope` sets the radius for nested navigators, and `PrismThemeData.pageTransition` takes a `PrismPageTransitionStyle`.

- Read the device's display corner radius from `PrismPlatform.displayCornerRadius`, or from `PrismSystemChrome.displayCornerRadius` and `PrismSystemChrome.displayCornerRadiusOf(context)` in `primitives.dart`. iOS 26 and later use public UIKit API; earlier versions use a private lookup that `LIQUID_PRISM_DISABLE_PRIVATE_IOS_APIS` turns off, falling back to `PrismPageTransitionStyle.fallbackCornerRadius`.

- Add `PrismTransitionSnapshot`, a `SnapshotWidget` for animating a whole page as a still image while the glass in it keeps sampling the right backdrop.

- Add fold-aware layout: `PrismTwoPane` splits two panes across a vertical (book) or horizontal (tabletop) fold, and on an unfolded screen shows one or both panes by `panePriority` and `paneProportion`. `PrismFoldInfo`, `PrismFoldBuilder` and `PrismHingeAngleBuilder` report the fold, posture and hinge angle from both Android display features and iOS, and `PrismClearOfFold` moves a small control off a vertical fold without changing layout.

- Fix an isolated `PrismSystemChromeScope` keeping the host's `MediaQuery.displayFeatures` instead of replacing them.

## 2.1.0

- Keep glass blur steady when a nearby surface scales in or out.

- Lifted selection pills, segmented selections and switch thumbs cast the ring shadow native glass does: no filled drop shadow, a tighter ring that overlaps the edge and a faint inner shadow along the top. A tall pill in the vertical rail gets the same shadow as a wide pill in the bar.

- Fix bar buttons sitting 2 pt apart vertically on iPhone Duo when a screen has no title or a `PrismTitle`; the top control row is 48 pt for every title variant there, so content under the bar starts 4 pt lower on those screens.

- Fix toolbar route flights on a folded iPhone Duo: rail actions morph across routes that set an explicit `PrismBackButton` or a custom `leading`, and rail actions placed at the bottom morph instead of disappearing.

- Fix a toolbar route flight drifting off its edge when the destination toolbar gains or loses an item during the transition.

- Expose `scrollPadding` (default `EdgeInsets.all(20)`) on `PrismTextField`, `PrismTextFormField`, and `PrismSearchField`, and automatically add the enclosing vertical scroll view's applied bottom inset (bottom bar and consumed keyboard in a `PrismScaffold`) so the caret stays visible while typing in growing multi-line fields.
- Add `PrismScaffold.chromeInsetsOf(context)`, a dependency-registering reader for the total insets (bars, side rail or docked sidebar, safe area, and consumed keyboard) an enclosing `PrismScaffold` applies around its `slivers` or `body`.
- Export `PrismTabReselection` from `package:liquid_prism/liquid_prism.dart` as well as `primitives.dart`.

- Add `glyphId` to `PrismToolbarItem`, `PrismToolbarItem.menu`, and `PrismBackButton` so a stateful custom glyph can declare its route-flight identity without changing its widget key and remounting on in-place toggles.

- Add `lerp` to `PrismThemeData`, every `Prism*Style`, `PrismOptics`, `PrismGlass`, `PrismShape`, `PrismSpring`, `PrismMotion` and `PrismControlMotion`. A field set on only one side switches at the midpoint instead of starting from zero or transparent, durations stay between their endpoints, and insets and sizes stay non-negative under overshooting curves.

- [Glass toasts](doc/components/toasts.md) in `PrismScaffold` and `PrismToastHost`, with lists, expandable stacks, queues, swipe dismissal, async tasks, progress, in-place action results, reusable `PrismToastPreset` values, custom controls through `PrismToast.custom` and a themeable `PrismToastStyle`.

- `PrismThemeData` is a Material `ThemeExtension`: put it in `ThemeData.extensions` and Prism widgets read it underneath any `PrismTheme`, wherever the two sit in the tree. A `MaterialApp` switching between light and dark animates it. `PrismTheme(inherit: false)` still ignores only ancestor `PrismTheme`s.

- Add `PrismTheme.maybeOf`, which returns null when neither a `PrismTheme` nor a `ThemeData` extension provides theme data.

- **Behaviour change:** `PrismTesting.reset()` now installs `PrismFakeMenuPlatform(nativeMenus: false)` under a widget-test binding, so menus open in the Flutter fallback on `TargetPlatform.iOS` after `reset()` alone instead of stalling on the missing native channel. Integration tests on a real binding still restore the native channel.

- Add `PrismAnimatedTheme`, which animates a change of its `data` like Material's `AnimatedTheme`.

- Export `PrismOptics`, `PrismLensStyle` and `PrismVerticalBarBehavior` from `package:liquid_prism/liquid_prism.dart` as well as `primitives.dart`, so setting `optics:` or `lens:` needs only the main import. A file that imports `primitives.dart` only for these types may now see an `unnecessary_import` lint; remove that import.

- `PrismScaffold.onRefresh` is a `Future<dynamic> Function()?`, so a block-bodied `async` callback can `return false;` to end the refresh as failed. Callbacks that return nothing, including `() async {}`, compile as before.

- Fix `PrismScaffold.bottomBar` dipping below its resting floor while the software keyboard animates through its first/last frames (short `viewInsets.bottom`); it now stays at its resting floor until the keyboard reaches it.

- In debug builds, `PrismSurface` asserts that `blur` is between 0 and 12, and `PrismTooltip` asserts that its resolved `waitDuration` and `showDuration`, from its `style` or the theme, are not negative.

- Add the `LIQUID_PRISM_DISABLE_PRIVATE_IOS_APIS` environment variable, which builds the iOS plugin without its two private UIKit lookups (the device Liquid Glass setting and the Dynamic Island or notch rectangle). Set it in your Podfile with CocoaPods, or in the build's environment with Swift Package Manager; glass then uses your theme's `glassTint` or 0.5, and pull to refresh estimates the housing from the safe area. Without it the plugin behaves as before. See [turning them off](doc/platform_integration.md#turning-them-off).

- Add `PrismMenuImage.pixelRatio`, the bitmap's pixels per point (finite and at least 1, default 1), so a bitmap drawn for a 2x or 3x screen shows at its point size in native and fallback menus instead of two or three times larger.

- Fix the iOS plugin never cleaning up when its Flutter engine is destroyed, as in add-to-app or with several engines. It now removes its menu overlay view, method and event handlers and observers, closes an open menu or colour picker, returns the Flutter view to standard dynamic range, and stops a menu that is still loading deferred items from waiting. Each engine has its own menu overlay, so menus and colour pickers open in that engine's window.

- Fix a native menu's light or dark appearance staying on the overlay that anchors later menus and colour pickers after the menu closes.

- Fix `PrismColorWell` treating the picker as shown when iOS refuses to present it; the well now runs `onFallback`.

- Deprecate the Swift `MenuOverlayHost.shared`. Each `LiquidPrismPlugin` owns its own host; create one with `MenuOverlayHost()`.

- The package asks the iOS plugin for the platform version on the `liquid_prism/system` channel instead of `liquid_prism/menus`. Tests that mocked `getPlatformVersion` on `liquid_prism/menus` to set `PrismPlatform.iosVersion` must mock it on `liquid_prism/system`, or call `PrismTesting.setIOSVersion`.

## 2.0.0

Upgrading from 1.x: raise the constraint to `^2.0.0`, run `dart fix --apply`, then follow the [2.0 migration guide](doc/migration-2.0.md).

### Breaking

- **iOS toolchain & Swift 6:** building for iOS requires Xcode 16+. The iOS plugin compiles in Swift 6 mode via SPM and CocoaPods, and `LiquidPrismPlugin` is `@MainActor`-isolated.
- **Optics & shapes:** removed `PrismOptics.cornerRadius` (use `shape: PrismShape.rect(cornerRadius: ...)`).
- **Renames (`dart fix --apply`):** `PrismToolbarItem.width` -> `extent`, `PrismColorWell.fallback` -> `onFallback`, `PrismButton`/`PrismToolbarItem` `onMenuSelected` getter -> `onSelected`, `PrismPlatform.supportsShaders` -> `Prism.isShaderSupported`, and `PrismEdgeBlur.preload()` -> `Prism.initialize()`.
- **Removals (`dart fix --apply`):** removed `PrismButton.destructive` (use `role: PrismButtonRole.destructive`) and no-op `PrismLensStyle.chromaticAberration`/`chromaticBand` (use `dispersion`).
- **`PrismMotion`:** replaced `response`/`bounce`, `pressResponse`/`pressBounce`, and `releaseResponse`/`releaseBounce` (and the `spring`/`pressSpring`/`releaseSpring` getters) with nullable `PrismSpring` fields (`travel`, `press`, `release`) plus `merge`. Component styles now merge field-by-field over theme motion, and explicit values override native adaptive scaling (`dart fix --apply` rewrites constructor pairs).
- **`PrismScrollEdge.fade`:** moved `extent`, `endExtent`, `sigma`, `fadeOpacity`, `plateau`, and `color` (renamed `fadeColor`) into `PrismScrollEdgeStyle`; unset `sigma`, `fadeOpacity`, and `fadeColor` now inherit from theme `scrollEdge`.
- **Internalized resolution helpers:** removed `PrismTitle.resolve`; internalized `PrismTitle.extentOf`, `PrismTitleStyle.resolved*`, `PrismScrollEdgeStyle.resolve`/defaults/hairlines, and `PrismNavigationBarStyle.titleSpring`/`titleHideSpring` (use `revealSpring`/`hideSpring`).
- **Directionality & nullable labels:** `PrismTitleStyle.padding` is now `EdgeInsetsGeometry?`; `PrismButton`/`PrismButton.menu`/`PrismButton.toggle` `label` is nullable when `child` + `semanticLabel` is given; `PrismSearchField.placeholder`/`clearLabel`/`cancelLabel`, `PrismTextField.clearLabel`, and `PrismBadge.semanticLabel` are nullable (null uses `PrismLocalizations`).
- **Badges & localization:** removed `PrismBadge.text` getter (use `PrismLocalizations.of(context).formatBadgeCount(count)`). `PrismLocalizationsDelegate`'s builder now receives `MaterialLocalizations?`, `PrismDefaultLocalizations` takes `[cupertino, material]`, and direct `PrismLocalizations` implementations must add `colorWellLabel`, `collapsedTabBarValue`, `colorWellValue`, `loadingButtonValue`, and `formatBadgeCount`.
- **Menus & testing:** removed `toMap`/`fromMap` from menu and system chrome value models (`PrismMenu`, `PrismMenuElement` subclasses, `PrismMenuIcon`, `PrismMenuAnchor`, `PrismMenuEvent`, `PrismSystemChromeData`) and removed `PrismMenus.debugSelect` (use `PrismTesting.selectMenuAction`).
- **Exhaustive enums & diagnostics:** `PrismMenuIcon` adds `PrismMenuIconData`; `PrismButtonVariant` adds `bordered`, `borderless`, and `plain`. Style/value classes mix in `Diagnosticable` (subclasses overriding `toString()` must accept `minLevel`).

### Added

- **Testing library (`package:liquid_prism/testing.dart`):** added `PrismTesting` (`reset`, `ensureInitialized`, `selectMenuAction`, `setSystemChrome`, `setIOSVersion`), `PrismFakeMenuPlatform`, `PrismFakeColorPicker`, and the [testing guide](doc/testing.md).
- **Migration tooling:** added `lib/fix_data.yaml` for `dart fix --apply` and the [2.0 migration guide](doc/migration-2.0.md).
- **Localization:** added `PrismLocalizations`, `PrismDefaultLocalizations`, `PrismLocalizationsDelegate`, and per-widget overrides (`PrismScaffold.overflowLabel`, `showSidebarLabel`, `hideSidebarLabel`, `refreshingAnnouncement`; `PrismLocalizations.showMenuActionLabel`, `searchButtonLabel`, `deleteSearchTokenActionLabel`).
- **Glass unions & shapes:** added `PrismUnion(id:, child:)` for `PrismGroup`, `PrismShape.concentric(minimum:, fallback:)` + `PrismContainerShape`, `PrismShape.uneven(...)`, `PrismShape.ellipse`, `PrismShape.custom(border)`, and `PrismShape.path(textDirection:)`.
- **Render mode & frosted fallback:** added `PrismThemeData.renderMode` and `PrismSurface.renderMode` (`PrismRenderMode.frosted` / `auto`).
- **Color well:** added `PrismColorWell` and `PrismColorWellStyle` presenting native `UIColorPickerViewController` on iOS (`onChanged`, `onChangeEnd`, `supportsAlpha`, `title`) and invoking `onFallback` off iOS.
- **Buttons:** added `PrismButton.toggle(selected:, onChanged:)`, `PrismPressable.toggled`/`semanticValue`, `PrismButtonRole` (`cancel`, `confirm`, `close`, `destructive`), and non-glass `PrismButtonVariant.bordered`, `borderless`, and `plain`.
- **Tab bar & scaffold chrome:** added `PrismScaffold.tabBarAccessory` + `PrismTabBarAccessoryPlacement`, `PrismScaffold.tabBarSearch` + `PrismTabBarSearch` (`copyWith`), `PrismScaffold.tabBarMinimizeBehavior` + `PrismTabBarMinimizeBehavior` (plus `PrismTabBar.minimized`/`onExpand`), `PrismScaffold.tabBarBuilder`, and `PrismTab.role` / `PrismTabRole` (`prominent`, `search`).
- **Slider track options:** added `neutralValue`, `enabledMin`, `enabledMax`, `ticks` (`PrismSliderTick`), `snapsToTicks`, `minimumValueLabel`, `maximumValueLabel`, and `PrismSliderStyle.showTicks`, `tickColor`, and `valueLabelSpacing`.
- **Search minimization, scopes & tokens:** added `PrismSearchField(minimized: true)`, `scopes: PrismSearchScopes<T>`, and typed tokens via `PrismSearchController<T>` / `PrismSearchToken` / `onTokenRemoved`, with `PrismSearchStyle` (`scopeSpacing`, `scopeStyle`, `tokenColor`, `selectedTokenColor`).
- **Toolbars & back history:** added `PrismToolbarItem(overflow: PrismToolbarOverflow)` (`priority`, `never`, `always`, `automatic`), `PrismScaffold.overflowMenu`, `PrismToolbarStyle.overflowIcon`, `PrismToolbarItem(prominent: true)`, `PrismToolbarItem(sharedBackground: false)`, `PrismScaffold`/`PrismSliverAppBar` `titleMenu`/`onTitleMenuSelected`, and `PrismBackButton` long-press navigation history (`historyTitle`, `PrismBackButton.menu`, `onSelected`, `PrismToolbarStyle.showsBackHistory`).
- **Menus:** added `subtitle` to `PrismMenuAction`/`PrismSubmenu`/`PrismMenuDeferred`, `PrismMenuIconData` + `PrismMenuSfSymbol.fallback`, `primaryAction` on `PrismButton.menu` and `PrismToolbarItem.menu`, and `PrismMenuRegion.builder(trigger:)`.
- **Forms, inputs & focus:** added `PrismSliverFormSection`; added `groupId`, `keyboardAppearance`, and `contextMenuBuilder` to `PrismTextField`/`PrismTextFormField` (plus `clearLabel`, `onTap`, `onTapOutside`, `onFocusChange` on `PrismTextFormField`); added `focusNode`, `autofocus`, `onFocusChange`, and `mouseCursor` across `PrismSwitch`, `PrismSlider`, `PrismSegmentedControl`, tappable `PrismTitle`, `PrismMenuRegion` (Enter/Space opens), and `PrismColorWell` (`onFocusChange`, `mouseCursor`).
- **System chrome, colors & utilities:** added `PrismSystemChromeScope`, `PrismSystemChromeData.layoutMargins`, `PrismColors.systemBackground`/`systemGroupedBackground`/`opaqueSeparator`/`highContrast`, directional `PrismStretch.alignment`, `PrismSpring.copyWith(physics:)`, and `Diagnosticable`/`debugFillProperties` across styles, value types, and public widgets.
- **Packaging & platform docs:** declared Android support in `pubspec.yaml`, trimmed published archive size, split standalone `example/lib/main.dart` from `example/lib/showcase_main.dart`, and added [platform integration](doc/platform_integration.md) docs disclosing private UIKit lookups.

### Changed

- **Graceful shader load failure:** `Prism.initialize()` now completes with frosted fallback and reports errors once through `FlutterError.onError` instead of throwing.
- **Toolbar & bar item route flights:** across opaque `PageRoute` pushes/pops and interactive back swipes between `PrismScaffold` pages, leading/trailing/bottom capsules, Back/Close buttons, custom widget glyphs, and the iPhone Duo rail stay in place, morph, bulge, and swap glyphs on UIKit-fitted springs (same-tint capsules only; wrap a page in `HeroMode(enabled: false)` to opt out). Under Reduce Motion, items stay pinned and cross-fade without bulging.
- **Accessibility & display settings:** glass and controls now follow iOS Reduce Transparency (`PrismThemeData.reduceTransparency`), Increase Contrast (`MediaQueryData.highContrast`), Reduce Motion (`MediaQueryData.reduceMotion`), and On/Off Switch Labels (`MediaQuery.onOffSwitchLabelsOf`).
- **Theming & colors:** `PrismTheme` is now an `InheritedTheme`; `PrismTheme.brightnessOf` resolves `PrismTheme` -> `CupertinoTheme`/`MaterialApp` -> platform; `PrismThemeData.merge` accepts null; `CupertinoDynamicColor` resolves everywhere Prism takes a color; regular glass buttons and toolbar icons default to label color; `PrismThemeData.foregroundColor` applies only to accent-tinted selected tabs and sidebar icons.
- **Scaffold defaults & insets:** `PrismScaffold` defaults to opaque `PrismColors.systemBackground` (pass transparent `backgroundColor` for wallpapers; configurable via `PrismScaffoldStyle.backgroundColor`), outermost scaffold manages status bar style (`systemOverlayStyle`/`setsSystemOverlayStyle`), half-scrolled large titles snap on release, `PrismScaffold(slivers:)` consumes applied insets from sliver `MediaQuery`, body `viewPadding` includes covered bars, and `tabBarPlacement: sidebar` with a non-`PrismTabBar` asserts in debug.
- **Native layout parity:** matched iPhone margins (21pt floating tab bar, 28pt bottom toolbar edges, 28pt bottom / 10pt above keyboard without tab bar), `PrismToolbarStyle.groupSpacing` default 12pt (and 12pt trailing gap), `layoutMargins` for bar titles, iPhone Duo 48pt+10pt bar frame and full-width scroll edges, shared `PrismSliverAppBar` layout, sidebar toggle placement, 12pt `PrismFormRow` label gap, single-element accessibility for `PrismFormRow` without `child`, 44pt `PrismColorWell` hit target (disabled off iOS without `onFallback`), and Duo rail incremental overflow folding/scrolling.
- **Semantics & localization defaults:** delegate common strings to Material/Cupertino localizations ("Clear", "Cancel", locale-grouped badge counts), announce "In progress" for loading buttons, expose bar titles as level-one headings, consolidate tap targets into single labelled semantics nodes, support Up/Down arrow stepping on `PrismSlider`, avoid stealing text-field focus on control touch, and expose a "Show menu" custom action for long-press `PrismMenuRegion`.
- **Fallback menus & menu typing:** fallback menus open in plain `CupertinoApp` without Material localizations, render menu/submenu titles and destructive submenu color, drop placeholder dots for unmapped SF Symbols, report checked/mixed/singleSelection semantics, present on the root overlay, track `prismMenus.isPresented`/`dismiss()`, and document untyped `Object?` selection callbacks.
- **Rendering & performance:** reuse uniform buffers in place (saving ~37 KB/frame across 7 surfaces), skip backdrop passes when faded to 0 via `PrismPresence`/`PrismVisibility.driven` (including search field contents), draw a flat tinted face (with debug warning) when isolated by saveLayer/filters/filtered `Transform`, and resolve `PrismTransition.matchedGeometry` and entering/leaving stretch at paint time.
- **Navigation bar docs:** documented `PrismNavigationBarStyle.gutter` as title inset (`contentPadding` moves controls and titles).

### Fixed

- Fixed glass retaining popped pages' layers, merged glass rebuilding outlines every frame, and concentric shapes keeping stale corners after container shape changes.
- Fixed HDR glass staying active on iOS after runtime disable, iOS system chrome observer leaking on engine detach, replaced native iOS menus reporting as presented when never shown, and uncaught errors on native menu event streams.
- Fixed glass turning flat on Cupertino sheets and opaque faded pages, disabled glass `PrismSegmentedControl`/thumbs disappearing under dimmed layers, scroll-edge blur mirroring vertically on Android OpenGL ES Impeller, and the sidebar Hide button refracting an offset backdrop in RTL/slide.
- Fixed duplicate hero tag errors when two `PrismScaffold`s share a route, non-opaque routes (`showCupertinoSheet`) joining toolbar flights, `PrismTooltip` overlay/tracking/safe-area/group issues (`useRootOverlay`), `PrismTitle` avatar jumping when toggling `subtitle`, centred toolbar reveal anchor flipping, sidebar toggle vertical jump and last row under the home indicator, and `PrismScaffold` body remounting when `tabBar`/`backgroundColor` toggles null.
- Fixed reversed scroll views (`ListView(reverse: true)`) and centered `CustomScrollView`s in `PrismScaffold`/`PrismScrollEdge.fade`, `PrismScaffold`/`PrismSliverAppBar` rebuilding every keyboard frame, `PrismRefreshController` dispose/detach notifications, clearing `historyTitle` back to null, `PrismStretch.driven` initial values, `PrismSegmentedControl` `fitLabels` measuring `Icon`s, web-on-iPhone haptics, disabled `PrismTooltip` semantics, folded rail menu callbacks/disabled items, and widget-owned menus staying open after unmount.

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
