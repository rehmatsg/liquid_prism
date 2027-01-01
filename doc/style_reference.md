# Style reference

All style fields are optional. Omission inherits; values below are the resolved
native defaults when neither a local style nor a theme supplies an override.
Lengths are logical pixels. See [customization](customization.md) for precedence
and [components](components.md) for usage.

Styles, themes, optics, motion and data objects implement value equality
(`operator ==` and `hashCode`). Import `package:liquid_prism/liquid_prism.dart`
for component styles, `PrismLensStyle` and `PrismOptics`.

## Shared lens: `PrismLensStyle`

| Fields | Default / meaning |
| --- | --- |
| `glass` | Clear, with surface interaction disabled (the control owns input) |
| `optics` | Computed native recipe; an override replaces the complete packet |
| `blur` | Zero, or explicit optics' frost; 0–12 |
| `shape` | Capsule; a tab's explicit `selectionShape` takes precedence |
| `minifyUnderlay` | True for switch/segment/tab, false for slider |
| `shadow` / `scaleShadows` | True / true |
| `shadowOpacity` / `shadowBlur` / `shadowOffset` | Lifted ambient shadow: .1 / 5 / (0, 6) |
| `ringOpacity` / `ringBlur` / `ringWidth` / `ringOffset` | Lifted shadow ring: .055 / 4 / 2 / (0, 4); slider .2 / 3 / 4 / (0, 8) |
| `dispersion` | Full-lift colour split as `PrismOptics.dispersion`, 1, 0–3; explicit 0 off |
| `rimWidth` / `rimRefraction` | Rim band and its displacement for a 37.2-point lens; defaults are each lens's native rim at its own height: slider 6.66 / 11.1, switch 6.9 / 11.5, segment 7.04 / 8.8, tab pill 7 / 10.5 |
| `rimLight` | Rim key/fill highlight strength at full lift: slider 1, others .6 |
| `faceBlack` | Lens face black point, 0–1: slider .1, others 0 |
| `heldContactShadow` | Keep the resting contact shadow while lifted: slider true, others false |

Shadow blur/offset/width are reference metrics for a 37.2-point-high lens. They
scale with actual height unless opted out; opacity does not. `shadow: false`
also removes the resting slider shadow. Ambient/ring fields customize lifted
shadows; the resting slider shadow retains its native recipe. Rim fields scale
with lens height like shadow metrics and are ignored when `optics` is supplied.
`dispersion` scales with lift and is ignored when `optics` is supplied, whose own
`dispersion` applies instead. It affects the backdrop and refracted foreground.

## Buttons: `PrismButtonStyle`

| Fields | Default / meaning |
| --- | --- |
| `variant` | `PrismButtonVariant.regular`; prominent is the tinted preset; `bordered`, `borderless` and `plain` draw no glass |
| `glass`, `optics`, `blur`, `motion`, `shape` | Component overrides of surface/theme settings; `glass`, `optics` and `blur` do not apply to the flat variants, `shape` outlines the bordered fill |
| `padding` | Standard/menu: horizontal 20, vertical 15, matching the native large button's 50.3-point height with a 17-point label; icon: 12 all sides |
| `minimumSize` | Standard/menu: no added minimum; icon: 48×48 |
| `textStyle` | 17-point regular in the app font, merged over `PrismThemeData.textStyle` |
| `iconSize` | Ambient icon size |
| `foregroundColor` | Label color; destructive red; prominent white; bordered and borderless use the tint |
| `tintColor` | Material tint override; prominent uses the theme accent by default; colors the content and fill of bordered and borderless |
| `loadingIndicator` | Built-in activity indicator; optional replacement widget |

An icon button defaults to `PrismShape.circle`. Explicitly colored child content
keeps its own colors. Disabled controls use the semantic disabled label.
A bordered button fills a capsule with the tertiary system fill, or with its
tint at that fill's opacity when a `tintColor` or the destructive role is set;
disabled, it returns to the neutral fill. The flat variants dim to half opacity
while held instead of stretching.

## Switches: `PrismSwitchStyle`

| Fields | Default / meaning |
| --- | --- |
| `scale` | 1; multiplies geometry |
| `width`, `trackHeight`, `hitHeight`, `inset` | 63 / 28 / 44 / 2, before scale |
| `thumbSize`, `liftedThumbSize` | 37×24 / 58×38⅓, before scale |
| `activeColor` | Theme tint if supplied, otherwise semantic green |
| `inactiveColor`, `thumbColor` | Tertiary label / white |
| `haptics` | True on iOS user changes |
| `trackShape`, `lens` | Capsule / partial shared-lens override |
| `motion` | Partial `PrismControlMotion` override; native timing otherwise |

Hit width/height remain at least 44. Width must exceed the resting thumb width
plus both insets. Parent layout constraints still apply; leave room for the lens.

## Sliders: `PrismSliderStyle`

| Fields | Default / meaning |
| --- | --- |
| `width`, `scale`, `hitHeight`, `trackHeight` | 300 / 1 / 44 / 6, before scale |
| `thumbSize`, `heldScale` | 37×24 / 1.55; hold scale multiplies both thumb axes |
| `activeColor`, `inactiveColor`, `thumbColor` | Theme accent / semantic slider track / white |
| `showTicks`, `tickColor` | Null: draws explicit `ticks` only, no division ticks / `PrismColors.opaqueSeparator`; 3-point dots 4 points under the track |
| `valueLabelSpacing` | 12, before scale; gap between the track and each value label |
| `trackShape`, `lens` | Capsule / partial shared-lens override |
| `motion` | Partial `PrismControlMotion` override; native timing otherwise |
| `haptics` | True: iOS light impact when user input reaches the minimum or maximum |

Preferred width is constrained by the parent; the resting thumb fits narrow widths
proportionally. Hit height stays at least 44. Track fill uses the resting thumb
width for its continuous endpoint blend, even when the held knob grows or flexes.

## Segments: `PrismSegmentedStyle`

| Fields | Default / meaning |
| --- | --- |
| `variant`, `glass` | `plain` / regular glass; `glass` only applies to the glass variant |
| `width`, `scale`, `hitHeight` | 300 / 1 / 44, before scale |
| `trackHeight`, `thumbHeight`, `selectionInset` | 32 / 28 / 2, before scale |
| `liftInset` | (12, 8) extra space on each side, before scale |
| `labelStyle` | 13-point; medium selected, regular unselected |
| `backgroundColor`, `thumbColor` | Tertiary system fill / white in light, translucent gray in dark |
| `foregroundColor`, `selectedForegroundColor` | Semantic label / black in light, white in dark |
| `trackShape`, `lens` | Capsule / partial shared-lens override |
| `motion` | Partial `PrismControlMotion` override; native timing otherwise |

`refractContent`, `contentRefraction` and `contentDepth` default to true / 14 /
11.2 for the held selection's foreground lens.

The glass variant defaults to track 44, selection 36, inset 4 and 15-point
regular labels, after a segmented picker in an iOS navigation toolbar. Use
track 48 and selection 40 in 48-point bars.

Segments divide final width equally. `foregroundColor` overrides both label states;
`selectedForegroundColor` applies only to the resting selected label. Child text
and artwork can override ambient styling themselves.

## Tabs: `PrismTabBarStyle`

| Fields | Default / meaning |
| --- | --- |
| `glass`, `optics`, `blur`, `motion` | Housing/travel overrides; lifted optics use `lens` separately |
| `height`, `padding`, `iconSize`, `labelStyle` | 54-point minimum, horizontal 8 / vertical 4 padding, 25-point symbols, 10-point labels with 1.2 line height; text can require greater height |
| `sizing` | `PrismTabBarSizing.compact`; `.fill` fills a bounded main axis |
| `minimumTabWidth`, `labelPadding` | 86 / 32; spacing uses the widest measured label |
| `labelBehavior` | Always; selected/never hide visual labels, not semantic names |
| `selectedColor`, `unselectedColor` | Theme `foregroundColor`, else calibrated accent / semantic label |
| `selectionColor`, `selectionBlur` | Native resting pill recipe / the native pill's 2-point extra blur (2.32 for the engine), 0–12 |
| `shape`, `selectionShape`, `lens` | Capsule housing / capsule pill / shared-lens override |
| `haptics` | True for user selection feedback |
| `refractContent`, `contentRefraction`, `contentDepth` | True / 14 / 11.2; lifted glyph displacement and rim depth |
| `rimRefraction` | 1, 0–2; multiplier for the lens dispersion (backdrop and foreground) and bright glint, 0 off |

Height/content defaults depend on text scale and available width. Set
`selectionShape` to override shared lens shape for this bar. Housing minification
and glyph refraction are separate effects. Tab motion uses style/theme
`PrismMotion`; see [motion scope](motion_and_lenses.md).

## Toolbars: `PrismToolbarStyle`

| Fields | Navigation / bottom defaults |
| --- | --- |
| `size` | Bottom unless explicitly navigation |
| `height`, `inset`, `spacing` | 44 / 4 / 16; bottom: 48 / 5 / 14 |
| `iconSize` | 25.5 |
| `foregroundColor`, `pressedColor` | Label color, not theme `foregroundColor` / no press fill (explicit color opts in) |
| `shape`, `itemShape` | Capsule / capsule |
| `glass`, `optics`, `blur`, `motion` | Component overrides of material/theme settings |
| `backIcon`, `closeIcon` | Back chevron / close mark of `PrismBackButton` |
| `overflowIcon` | Three dots on the overflow menu item |
| `backIconShift`, `backIconMirrors` | .5 toward the tip / true, the shift mirrors in RTL |
| `showsBackHistory` | True; a long press on `PrismBackButton` lists the earlier pages |

Each `PrismToolbarItem` owns its extent (38 default, at least 36), selected state,
prominence, shared background, label, callback/menu, key and optional
foreground. An item off the shared background keeps the lone-capsule slot and
gaps but draws no glass. A prominent item
takes the lone-capsule geometry and the group gap on both sides; its glass takes
the toolbar `glass` tint, else the theme `PrismButtonStyle.tintColor`, else the
accent, and its glyph the toolbar `foregroundColor`, else the button style's,
else white. These match native `.glassProminent` and `role: .confirm` bar items
on iOS 27.1: a 48-point circle on the rail, system blue fill, white glyph and
the same gap as between two ordinary groups ([native state probe](https://github.com/rehmatsg/liquid_prism/tree/main/research/probes/native_state_probe),
scene `bars`). Style `groupSpacing` defaults
to 12 between capsules. `itemTransition` defaults to `PrismTransition.materialize`;
`itemTransitionStyle` overrides its springs and blur. Badge colors/typography
are listed below.

## Search: `PrismSearchStyle`

| Fields | Default / meaning |
| --- | --- |
| `height`, `restingInset` | 48 minimum, expands for text / 0, dissolves on focus |
| `showCancelButton`, `showClearButton` | True / true; clear requires nonempty enabled input |
| `cancelVisibility` | `focused`; `always` keeps cancel visible and tappable while unfocused |
| `textStyle`, `placeholderStyle` | 17-point label / secondary label |
| `iconColor`, `cursorColor`, `clearColor` | Label / theme accent / secondary label |
| `iconSize`, `clearWidth` | 20⅓ / 36 |
| `padding`, `prefixPadding` | Zero editor padding / 12 start and 8 end around the search icon |
| `cancelWidth`, `cancelSpacing` | 48 / 12; cancellation hides if it cannot fit |
| `shape`, `glass`, `optics`, `blur` | Capsule and component material overrides |
| `restingColor` | Tertiary system fill; a field at rest in a `PrismSearchBar` |
| `focusSpring` | 380 ms with zero bounce; field focus, shortening, cancel exit and the minimized field's expansion |
| `cancelSpring` | 520 ms with 0.22 bounce; cancel slides in, scales up and fades in |
| `scopeSpacing`, `scopeStyle` | 12 above the scope bar / glass segmented control filling the field width |
| `tokenColor`, `selectedTokenColor` | Tertiary system fill / theme accent with white text; 28-point capsule chips |

Apply this through search `style` or theme `search`.
`PrismSearchStyle.textStyle` sets the editor typography. Input configuration,
custom prefix/suffix and
controller/focus ownership stay on the widget. A custom suffix replaces clearing.
Autocomplete hooks (`fieldBuilder`, `suffixBuilder`, `groupId`, `onTapOutside`,
`onFocusChange`) are widget arguments; see [components](components/forms_and_search.md#hosting-autocomplete).

## Search suggestions: `PrismSearchSuggestionsStyle`

| Fields | Default / meaning |
| --- | --- |
| `glass`, `optics`, `blur`, `shape` | Regular glass, blur 12 / rounded rectangle with a 24-point radius |
| `backgroundColor` | White or dark grey at 72% over the glass, so rows stay readable |
| `gap` | 8 between the field and the list |
| `maxHeight`, `padding` | Five and a half rows, limited by the room beside the field / 6 above and below |
| `rowMinHeight`, `rowPadding` | 52, expands for text / 8 above and below, with the leading slot under the field's magnifier |
| `leadingSize`, `spacing` | 24-point leading slot / text starts under the field's text |
| `titleStyle`, `subtitleStyle` | 17-point label / 13-point secondary label |
| `iconColor`, `highlightColor`, `separatorColor` | Secondary label / tertiary system fill / quaternary label |

Apply through `PrismSearchSuggestions.style` or theme `searchSuggestions`.

## Text fields: `PrismTextFieldStyle`

| Fields | Default / meaning |
| --- | --- |
| `plain` | Null follows context: glass on its own, no surface inside a `PrismFormSection` |
| `height` | 48 minimum for one line, expands for text |
| `padding` | 16 horizontal on glass (plus 14 vertical when multiline) / zero when plain |
| `textStyle`, `placeholderStyle` | 17-point label / tertiary label |
| `cursorColor`, `clearColor` | Theme accent / secondary label |
| `showClearButton` | False; when true, appears while focused with text |
| `shape`, `glass`, `optics`, `blur` | Capsule, or 24-point corners when multiline, and material overrides |

Apply through `PrismTextField.style` or theme `textField`. Input configuration
(`obscureText`, `maxLines`, `maxLength`, keyboard, autofill, prefix and suffix)
stays on the widget.

## Forms: `PrismFormStyle`

| Fields | Default / meaning |
| --- | --- |
| `margin`, `cornerRadius` | 20 on each side / 26 |
| `backgroundColor` | White, or `#1C1C1E` in dark |
| `rowMinHeight`, `rowPadding` | 52 / 20 horizontal and 15 vertical |
| `showSeparators`, `separatorColor`, `separatorInset` | True / native hairline / 20 on both sides |
| `headerStyle`, `footerStyle` | 17-point semibold secondary / 13-point secondary |
| `labelStyle`, `errorStyle` | 17-point label / 13-point red |
| `sectionSpacing` | 35 above a section that has no header |

Apply through `PrismFormSection.style`, `PrismSliverFormSection.style`,
`PrismFormRow.style` or theme `form`.
Defaults come from the SwiftUI `Form` capture in
[native defaults](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/native_defaults.md).

## Color wells: `PrismColorWellStyle`

| Fields | Default / meaning |
| --- | --- |
| `size` | 28; the well's diameter, inside a hit area at least 44 square |
| `ringWidth` | 3; the hue ring, 0 hides it |
| `ringGap` | 2; clear space between the ring and the color |

Apply through `PrismColorWell.style` or theme `colorWell`. These defaults are
not yet measured against `UIColorWell`.

## Toasts

Apply `PrismToastStyle` through `PrismToast.style` or theme `toast`.
The [toast guide](components/toasts.md) covers timeouts and actions.

| Fields | Default / meaning |
| --- | --- |
| `layout`, `maxVisible` | Host theme settings. List by default, stack or queue as alternatives. Up to five per edge in list and stack. |
| `alignment`, `spacing` | Bottom center, with 8 points between messages or exposed in a stack. Directional alignments follow the text direction. |
| `margin`, `maxWidth`, `minHeight` | 16 outside the glass, up to 440 wide, at least 48 high |
| `padding` | 22 at an empty end, 12 beside an icon, 7 beside an action and 2 above and below the row |
| `shape`, `glass`, `optics`, `blur`, `shadow` | Adaptive glass capsule. Titles, progress and large text use a 24-point corner radius. |
| `backgroundColor` | Optional solid color with an adaptive foreground and light-mode shadow |
| `accentColor`, `iconSize` | 24-point glyph. Green for success, orange for warning and offline, red for error, secondary label for pending, blue for secure, label color for loading, otherwise the theme tint |
| `titleStyle`, `textStyle`, `maxLines` | 16-point semibold main label. A title adds a 14-point supporting message. One message line, or three with a title or large text |
| `actionStyle` | Contrasting capsule, minimum face of 64 × 34 with a 44-point touch target. An explicit button variant selects its own treatment. |
| `enterSpring`, `exitSpring` | 360 ms entry response with 0.22 bounce, 260 ms exit response without bounce. Reduce Motion skips both. |
| `updateDuration` | Overrides the 200 ms content transition and 280 ms resize. Set to zero for immediate updates. |
| `haptic` | Optional callback for presentation and changes of status |

## Tooltips: `PrismTooltipStyle`

| Fields | Default / meaning |
| --- | --- |
| `waitDuration`, `showDuration` | 500 ms hold or hover / 1500 ms after a touch ends |
| `preferBelow`, `offset`, `margin` | Above the target / 8 gap / 12 from screen edges |
| `maxWidth`, `padding` | 280 / 12 horizontal and 8 vertical |
| `textStyle` | 15-point label, centred |
| `shape`, `glass`, `optics`, `blur` | 14-point corners on regular glass |

Apply through `PrismTooltip.style` or theme `tooltip`. iOS has no touch
tooltip, so these defaults are chosen, not captured. `showsArrow` points the
bubble at its target; `shape` does not apply then, and `offset` is the distance
from the arrow's point, 2 by default.

## Tips: `PrismTipStyle`

| Fields | Default / meaning |
| --- | --- |
| `glass`, `optics`, `blur` | Regular glass, for tips beside a control |
| `cardColor` | Grouped background, for tips in the page |
| `cornerRadius` | 34, less at a corner the arrow is close to |
| `arrowSize` | 26 wide, 13 tall; `Size.zero` hides the arrow |
| `gap`, `margin` | 0 from the target / 10 from screen edges |
| `maxWidth`, `padding` | 382 / 22 horizontal and 18 vertical |
| `imageSize`, `spacing`, `imageColor` | 38 / 12 before the text / the tint |
| `titleStyle`, `messageStyle` | 17-point semibold label / 15-point secondary label |
| `actionStyle` | `PrismButtonStyle` merged over full-width buttons |
| `openSpring`, `closeSpring` | 330 ms with 0.2 bounce / 330 ms without |

Apply through the `style` of a tip's anchor, card or presentation, or theme
`tip`. Geometry and springs are measured from native tips on iOS 27.

## Transitions: `PrismTransitionStyle`

| Fields | Default / meaning |
| --- | --- |
| `enterSpring` / `exitSpring` | 280 ms / 280 ms, zero bounce; matched geometry 390 ms with 0.46 bounce / 500 ms with 0.3 bounce |
| `contentBlur` | 4; content blur at zero presence, 0 fades only |
| `materializeScale` | 1.2; the size materializing glass starts from and leaves at, 1 fades in place |
| `matchedScale` | 0.2; the size matched glass has on its neighbour's centre |
| `pulse` | 0.245; the fraction the neighbour swells by at its peak, 0 disables it |

The springs and blur are fitted by eye; the scales and the pulse are measured (see [the stretch and merge spec](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/native_stretch_merge_spec.md), section 5, which also records native's 0.5 s materialize spring).
Apply through `PrismVisibility.style` or theme `transition`.

## Scroll edges: `PrismScrollEdgeStyle`

| Fields | Default / meaning |
| --- | --- |
| `variant` | `soft`; `hard` stops at the bar's edge, as under a bar with a background |
| `sigma` | Full-strength blur sigma: soft 3 / hard 4 |
| `falloff` | Depth over which the effect falls off toward the content: soft 98 / hard 51 |
| `extension` | Reach past the bar: soft 50 / hard 0 |
| `floor` | Strength kept at the inner end: soft 0 / hard .25 |
| `fadeColor`, `fadeOpacity` | The scaffold's page background; a widget's `color` wins / .5 at a top edge, .45 at a bottom edge |
| `haze`, `hazeOpacity` | 32-point heavy blur blended in at .5 |
| `hairline` | Hard only: a one-device-pixel line, 10% black in light and 10% white in dark; false removes it |
| `revealExtent` | 16; scroll distance over which the effect arrives |
| `spring` | 320 ms, zero bounce; presence changes of `PrismScrollEdge.fade` |

Apply through `PrismScrollEdge.style`, the `scrollEdgeStyle` of
`PrismScaffold` or `PrismSliverAppBar`, or theme `scrollEdge`. The soft values
are the `PrismScrollEdgeStyle.default*` constants.

## Motion

`PrismControlMotion` exposes partial travel/tracking/lift/release/flex springs,
minimum lift, flex strength, maximum stretch and velocity decay. `PrismSpring`
accepts duration/bounce or Flutter physics. `PrismMotion` controls button/toolbar
press and tab travel. See [motion and lenses](motion_and_lenses.md) for their
separate scopes, native timings and input guarantees.

## Additional feature styles

| Style / field | Default / meaning |
| --- | --- |
| `PrismSegmentedStyle.sizing` | `fixed`; opt into `fitLabels` for Text/RichText/Icon |
| `PrismSegmentedStyle.labelPadding` | Horizontal 10 (measured) / vertical 8, before scale; fit mode only |
| Tab / toolbar `badgeColor` | System red (measured) |
| Tab / toolbar `badgeTextStyle` | 12-point medium, white (measured) |
| `titleDisplayMode` | `automatic`, `inline`, `inlineLarge`, `large` |
| `PrismNavigationBarStyle.titleStyle` | Compact 17-point semibold, or 15 with a subtitle under a plain title; a `PrismTitle` keeps 17. A single title promoted on the Duo rail uses 28-point bold, or 22 with a subtitle. |
| `PrismNavigationBarStyle.largeTitleStyle` | 34-point bold horizontally. 28 on the Duo rail, or 22 with a subtitle. |
| `titleAlignment` / `largeTitleAlignment` | Centered inline / leading expanded; automatic follows those defaults |
| `gutter` / `controlGap` | The window's leading layout margin, 16 when unreported and in sheets (measured: 16 on iPhone, 20 on the folded Duo) / 12; `gutter` insets the titles only, controls keep the measured 16-point edge |
| `contentSpacing` | 12 below a standard bar, 10 below a bare Duo title row (the rest of its 58-point bar), 16 below a Duo accessory or in other rail/sidebar layouts |
| `minimizationBehavior` | `automatic` reveals titled rail bars on reversal and pins horizontal bars. Also accepts `never`, `onScrollDown`, `onScrollUp`. |
| `minimizationRestoration` | Automatic restores on reversal. Pair `atScrollEdge` with explicit `onScrollDown` for edge restoration. |
| `minimizationSafeArea` | Automatic moves the pinned clearance with the bar on a rail and keeps it fixed horizontally. `enabled` and `disabled` override this. Scroll extent and caller-owned body padding stay stable. |
| `minimizationThreshold` | Fitted initial travel 13⅓ points, after large-title collapse |
| `titleCapsule` (`PrismTitleStyle`) | `PrismTitle` geometry: avatar 64, tucked 6 under; inline capsule matches bar control height (44 top, 48 rail), adapting default vertical insets to content; explicit padding/minimum heights and larger text can grow it; above-avatar capsule at least 38 tall with 14 × 9 padding; leading 22 (`leadingSize` also sets the docked size when an avatar moves into `leading`), a circle (`leadingCornerRadius` half its size) as far from the start as from the top and bottom, and 10 gap; with a subtitle, a continuous rounded rectangle at the one-line capsule's radius; regular glass |
| `revealExtent` | The large title's row, 52 at default size (measured); zero swaps on the first pixel |
| `revealSpring` / `hideSpring` | Native-fitted inline fade/rise springs: mass 1, stiffness/damping 225/28.3 entering, 93.3/18.22 leaving |
| `inlineTitleDelay` | Fitted 12 ms onset after the large fade, only when starting at rest; zero disables it |
| `largeTitleFadeDuration` / `largeTitleFadeCurve` | Measured 200 ms / `Curves.easeInOut`; independent of inline springs |

Measured on iOS 27: badges are 18.33-point capsules (18 on toolbar items) with
4 points of padding; a tab badge's leading edge sits 5 points inside the glyph's
trailing edge, its top 24.5 above the glyph's centre; a toolbar badge sits 2.8
points above the capsule and overhangs the item by 3. The icon-only tab pitch is
86, as for labelled tabs.
See [evidence and adoption](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/package_features_spec.md).

Theme `haptics` replaces native calls with `PrismHaptics`, subject to component
haptics flags. Scaffold titles resolve `navigationBarStyle` above theme
`navigationBar`; scaffold `resizeToAvoidBottomInset` defaults true.

## Composition layout

| Style / fields | Default / meaning |
| --- | --- |
| `PrismButtonStyle.variant`, `size` | Regular glass / large; widget arguments override these |
| `sizing`, `labelPlacement`, `spacing`, `alignment` | Intrinsic / trailing / 8 / center |
| `minimumSize`, `maximumSize` | Native preset minimum / unbounded visual maximum; hit area at least 44 where possible |
| `PrismToolbarStyle.textStyle` | 17-point semibold text actions; labels measure their width |
| `PrismNavigationBarStyle.titleAlignment` | Automatic centers the inline title, or starts it at the leading edge beside an iPhone Duo rail and with more than one action; explicit leading/trailing remain available |
| `controlRowHeight`, `contentPadding`, `largeTitleExtent` | 44 for standard bars or 48 for the Duo title row, whose bar frame ends 10 points lower / zero / measured typography |
| `PrismScaffoldStyle.tabBarMargin`, `tabBarMaxWidth`, `tabBarAlignment` | Bottom 21 at the sides and bottom (native); explicit top/side 12 all around / 400, unbounded for a landscape phone without an accessory / center |
| `bottomBarMargin`, `bottomBarMaxWidth`, `bottomBarAlignment` | iOS: 28 from the bottom, 10 above the keyboard (native); 8 above tabs / unbounded / center |
| `backgroundColor` | `PrismColors.systemBackground`, `#1C1C1E` in dark on an elevated surface such as a sheet; the widget's `backgroundColor` wins; fully transparent paints nothing |
| `systemOverlayStyle`, `setsSystemOverlayStyle` | Status bar content follows `PrismTheme.brightnessOf` on the outermost scaffold / true |

Alignment uses the dock's cross axis. Directional insets/alignment follow RTL.
Explicit zero margins replace package gaps. Top/side docks and their body insets
avoid the keyboard; bottom tabs hide while it is open. Custom toolbar content owns
its own gestures and semantics.
