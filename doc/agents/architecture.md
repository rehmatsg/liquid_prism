# Architecture

## Public boundary

- `package:liquid_prism/liquid_prism.dart` exports consumer widgets, styles, themes, motion, haptics, badges, and native menus.
- `package:liquid_prism/primitives.dart` exports low-level optical, pressable, edge-blur, and system-chrome building blocks (`PrismPressable`, `PrismSelection`, `PrismEdgeBlur`, `PrismEdgeFade`, `PrismPresence`, `PrismSystemChrome`, `PrismTabReselection`) and re-exports `PrismOptics`, `PrismLensStyle` and the system-chrome data types the main barrel also exports.
- `package:liquid_prism/testing.dart` exports test hooks for apps (`PrismTesting`, `PrismFakeMenuPlatform`, `PrismFakeColorPicker`); `lib/src/testing/` implements them over the internal bridges, and nothing in the main barrels imports it.
- `lib/src/` is private implementation detail organized by domain:

| Directory | Responsibility |
| --- | --- |
| `lib/src/core/` | `PrismGlass`, `PrismShape`, `PrismContainerShape`, `PrismOptics`, `PrismColors`, `PrismMotion`, `PrismSpring`, `PrismStretchPhysics`, `PrismHaptics`, `PrismBadge`, `PrismLensStyle`, `PrismLocalizations`, `PrismPlatform` |
| `lib/src/theme/` | `PrismTheme`, `PrismThemeData`, native tint matrices, accent vibrancy |
| `lib/src/rendering/` | `Prism.initialize()`, `PrismSurface`, internal `RawPrismSurface`, render objects/layers, `PrismGroup`, `PrismEdgeBlur`, `PrismEdgeFade`, `PrismVisibility`, `PrismRecipe` (`PrismRole` ABI), `ContentLensWindow`, `PrismDisplay`, superellipse uniforms |
| `lib/src/controls/` | `ControlGestureRecognizer`, `ControlInteraction`, `ControlLens`, `PrismPressable`, `PrismSelection`, `PrismButton`, `PrismSwitch`, `PrismSlider`, `PrismSegmentedControl`, `PrismSearchField`, `PrismTextField`, `PrismFormSection`, `PrismTooltip`, `PrismTipAnchor`, `PrismTipCard`, the callout shape and placement they share, `PrismStretch`, `PrismColorWell` and its native picker bridge, and their `Prism*Style` classes |
| `lib/src/navigation/` | `PrismScaffold` and `PrismScrollSource` (split under `scaffold/`), `PrismSliverAppBar`, `PrismNavigationBarStyle`, `PrismTitle`, `PrismTabBar`, `PrismToolbar`, `PrismBackButton`, `PrismScrollEdge`, `PrismRefreshController`, `PrismSystemChrome`, `PrismSystemChromeScope`, `PrismSidebar`, `PrismTabReselection` |
| `lib/src/menu/` | `PrismMenu` models, platform interface, method channel, engine, `PrismMenuRegion`, `prismMenus` facade, and Material fallback |
| `ios/liquid_prism/Sources/liquid_prism/` | Swift UIKit plugin, `UIMenu` presenter, `UIColorPickerViewController` presenter, system chrome, sensor housing, and EDR headroom observers |
| `shaders/` | Impeller GLSL fragment shaders (`glass.frag`, `glass_batch.frag`, `frost_fill.frag`, `edge_blur.frag`, `refresh.frag`, `tab_content.frag`) |

### Navigation and search field files

The large navigation widgets keep their `State` in the widget's own file and move self-contained pieces to sibling `@internal` libraries:

| File | Holds |
| --- | --- |
| `navigation/prism_toolbar.dart` | `PrismToolbar`, `PrismToolbarAnchor`, and segment reconciliation for its capsules |
| `navigation/toolbar_capsule.dart` | One toolbar capsule: item entry and exit, badges, menus, and the glyph cross-fade |
| `navigation/toolbar_stretch.dart` | The render object that materializes and stretches a capsule toward its anchor |
| `navigation/toolbar_back_button.dart` | `PrismBackButton` and its history menu |
| `navigation/scaffold/prism_scaffold.dart` | `PrismScaffold` and its state; the parts `chrome_layout_delegate.dart` and `sliver_page.dart` hold the chrome layout and the scaffold-owned scroll view |
| `navigation/prism_toast.dart` | `PrismToastController`, handles and `PrismToastSafeArea`. The scaffold and `PrismToastHost` share `toast_layer.dart` for placement, stacking and scheduling. Each view in `toast_view.dart` owns its springs, timeout and dismissal. |
| `navigation/scaffold/chrome_placement.dart` | `PrismChromePlacement` and the `PrismChrome` scope that tells the bars where the scaffold put them |
| `navigation/scaffold/tab_bar_accessory.dart` | The tab bar accessory, its placement and its motion between the bar, the rail and search |
| `navigation/scaffold/tab_bar_minimization.dart` | Minimizes the tab bar as the page scrolls |
| `navigation/scaffold/scaffold_toolbars.dart` | Splits toolbar content by axis, folds it onto the rail, and checks whether it can fly between routes |
| `navigation/scaffold/status_bar_tap.dart` | Scrolls to top on a status bar tap, ignoring taps that come from app pointers |
| `navigation/prism_tab_bar.dart` | `PrismTab`, `PrismTabBar`, and its gesture and lens state |
| `navigation/tab_bar_metrics.dart` | Tab bar padding, slot and height measurement |
| `navigation/tab_lens_halo.dart` | The halo painted under a held tab lens |
| `navigation/tab_selection_blur.dart` | The selection pill's blur, matched to the bar's frost |
| `navigation/prism_sliver_app_bar.dart` | `PrismSliverAppBar`, which sizes the bar and drives its minimization |
| `navigation/sliver_bar.dart` | The persistent header delegate and the bar it builds |
| `navigation/sliver_bar_layout.dart` | The bar's slots and layout delegate |
| `controls/prism_search_field.dart` | `PrismSearchField`, `PrismSearchScopes`, and the field's focus, expansion and token state |
| `controls/prism_search_bar.dart` | `PrismSearchBar`: when a page's field is plain and when it is glass |
| `controls/search_bar_scope.dart` | What the scaffold tells the bar, and the bar the field |
| `controls/prism_search_state.dart` | `PrismSearchState` and the scope that provides it |
| `controls/prism_search_suggestions.dart` | `PrismSearchSuggestions` and its item, page and request types |
| `controls/search_suggestions_session.dart` | The loader: debounce, pages, stale answers, errors |
| `controls/search_suggestions_overlay.dart` | Hosts a standalone field's panel in the page's overlay |
| `controls/search_suggestions_panel.dart` | The glass panel, its rows and hardware keys |
| `controls/search_token_chip.dart` | One search token chip |
| `controls/search_metrics.dart` | Search field token and text metrics |

## Ownership & invariants

- Values are parent-owned; controls propose updates and settle to the authoritative parent value if rejected.
- Every immutable style, theme, optics, motion, badge, tab, toolbar, and menu data class implements `==` and `hashCode` so `PrismTheme` (`InheritedWidget`) never triggers spurious rebuilds.
- Internal shader plumbing (`role`, `lensRim`, `underlay`, `resting`, `materialOptics`, `disabledProminent`) stays on `@internal RawPrismSurface`, never on public `PrismSurface`.
- External shadows paint after lifted lens capture so clipped shadow masks never refract inside the glass.
- `PrismScaffold` and `PrismSliverAppBar` place their leading control, trailing controls, inline title and large title through one internal `NavigationBarRow` (`lib/src/navigation/navigation_bar_row.dart`), so bounds, corner and rail avoidance, gaps and title clamping cannot drift between the two bars.
- Research probes, measurement specs, and benchmarks live under `research/` and are excluded from published archives via `.pubignore`.
