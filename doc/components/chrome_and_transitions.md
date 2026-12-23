# Adaptive chrome, toolbars & transitions

Adaptive iPhone/Duo/sidebar layout, toolbar composition and overflow, fold/platform state, and chrome overrides. See the [component guide index](../components.md) for imports and theme/style precedence.

## Adaptive layout

`PrismScaffold` places a `tabBar`, typed `toolbar` content and a
`leading` control over a full-window `body`. Consecutive `PrismToolbarItem`s
share a capsule; explicit `PrismToolbarGroup(items: [...])` entries create
separate capsules. An empty group draws nothing and materializes in when it gains
an item. In the iPhone Duo rail, groups stack, and the items that do not fit
fold into one "More" menu at the rail's end (see [Overflow](#overflow)). With no `leading`, a route that
can pop gets a `PrismBackButton`: a glass back chevron, or a close mark
on a fullscreen dialog, popping through `Navigator.maybePop`. Pass
`automaticallyImplyLeading: false` to suppress it, or your own
`PrismBackButton(icon: ...)` for a custom glyph.

Hold the back button to open a native menu of the earlier pages in the same
navigator, nearest first, as UIKit does; choosing one pops back to it. The tap
still pops one page, and VoiceOver offers the menu as a "Show menu" action. A
page is listed under the title from `PrismScaffold.historyTitle` (or
`PrismSliverAppBar.historyTitle`), else its route's title, such as
`CupertinoPageRoute(title: ...)` or `CupertinoPage(title: ...)`. Pages without
either are left out: a route's `settings.name` is an identifier such as `/`,
not a title. Pages are listed when their scaffold, sliver app bar or back
button has built, in the order they first built. A page whose `PopScope`
blocks popping stays, and its `onPopInvokedWithResult` hears the attempt. The
close button of a fullscreen dialog has no history.

```dart
PrismScaffold(
  title: const Text('Mailboxes'),
  historyTitle: 'Mailboxes',
  slivers: [...],
)
```

Pass `PrismBackButton(menu: ..., onSelected: ...)` to show your own menu
instead, with `onSelected` receiving the chosen action's value, or set
`PrismToolbarStyle(showsBackHistory: false)` in the theme to turn the history
off.

To use an icon pack's glyphs everywhere, including the implied button, set
them in the theme:

```dart
PrismThemeData(
  toolbar: PrismToolbarStyle(
    backIcon: Icon(MyIcons.chevronLeft),
    closeIcon: Icon(MyIcons.close),
    backIconMirrors: false,
  ),
)
```

The back glyph is shifted `backIconShift` (.5) points toward its tip so its
mass reads centred; the close mark is not shifted.

| Window | Placement |
| --- | --- |
| iPhone, portrait or landscape | Actions in a 44 pt top bar, tab bar floating 21 pt above the bottom edge |
| iPhone Duo beside its sensor bar, folded or unfolded | Actions and an icon-only tab bar stacked in a 48 pt rail inside that side's safe area |

On iOS 27.1 and later the plugin reports where UIKit itself would put its
bars: `UITraitCollection.verticalBarEdge` picks the rail and its edge
(including the left edge for an app on the left of Split View, and horizontal
bars on the inner display in portrait), and the status bar's reserved region
sets where the rail's actions begin. Elsewhere, `PrismChromePlacement.resolve`
picks the rail when one side's safe area is at least 48 pt deeper than the
other. Pass `placement` to force one. The [adaptive layout
measurements](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/native_adaptive_layout.md) record the native frames this follows.

The body receives `MediaQuery.padding` that includes the space the chrome
covers plus 12 points below the top bar's capsules (16 beside a rail or
sidebar), so scroll views keep content clear while it still shows through the
glass; see [Content under glass](#content-under-glass). When that padding
changes while the page is scrolled, the scaffold moves the scroll view's offset
by the same amount so the content stays still on screen; see
[navigation](navigation.md). Its `viewPadding` is at
least as large, so `SafeArea(maintainBottomViewPadding: true)` clears the bars too. When the device is partly folded, the fold reaches the body as a
`MediaQuery.displayFeatures` entry; `DisplayFeatureSubScreen` keeps content out
of it. Read `PrismScaffold.placementOf(context)` to adapt your own layout.
For overlays outside the body, such as a sheet's drag handle, use
`PrismScaffold.contentInsetsOf(context)` to align with its content area.
This includes physical safe insets and the rail's minimum width, but not measured
top/bottom bar coverage or the keyboard. An explicit `placement` argument overrides
the nearest scaffold or system placement.

`PrismScaffold(slivers:)` removes the insets it applies from its slivers'
`MediaQuery` (as `SliverSafeArea` does), so nested scroll views do not pad
themselves twice. Inside `slivers`—or inside any nested scroll view in `body`
that strips `MediaQuery.padding`—read `PrismScaffold.chromeInsetsOf(context)`
to get the total insets the enclosing scaffold applies around its content (bars,
side rail or docked sidebar, safe area, and consumed keyboard). It registers a
dependency, so slivers rebuild when bar height, the rail, or the keyboard
changes, and returns `EdgeInsets.zero` outside a `PrismScaffold`. Do not add
either reader's insets on top of a `body`'s own `MediaQuery.padding`, which
already includes them.

A scaffold nested in another scaffold's body shares its window: it inherits the
host's rail, safe area, size class and status bar reserved regions. To draw a
page as its own window instead, such as a scaled phone preview, give it its
own `MediaQuery` and wrap it in `PrismSystemChromeScope`:

```dart
MediaQuery(
  data: MediaQuery.of(context).copyWith(
    size: const Size(360, 460),
    padding: const EdgeInsets.only(top: 20),
    viewPadding: const EdgeInsets.only(top: 20),
    displayFeatures: const [],
  ),
  child: const PrismSystemChromeScope(child: LibraryPage()),
)
```

Scaffolds inside the scope take their safe area from that `MediaQuery` alone,
place their chrome as if no system report existed, ignore the device's Dynamic
Island and leave the status bar style to the host. Pass `data` to simulate a
`PrismSystemChromeData` report inside the scope, for example a rail with
`PrismSystemChromeData(verticalBarEdge: AxisDirection.right)`.

When the rail is too short for both the actions and the tab bar, the actions
collapse into one "More" item whose native menu lists them, as native bars do
before compressing the tab bar. A menu item becomes a submenu whose choices
still reach its `onSelected`, and a disabled item becomes a disabled row.

Inside the scaffold, `PrismTabBar` and the actions group adopt the
placement's axis. Set `axis` on either widget to choose it yourself. A vertical
tab bar is icon-only; labels remain the accessible names. Arrow up and down move
between its tabs, and it reads top to bottom in both text directions.

The scaffold hides a bottom tab bar while the keyboard is up and adds the
keyboard height to the body's bottom padding. Native popup menus close when the
window resizes, as UIKit menus do.

Because the body's padding absorbs the keyboard, `MediaQuery.viewInsets` reads
zero below the scaffold. `PrismPlatform.keyboard` (also
`PrismSystemChrome.keyboard`) reads the window instead, so it reports the
keyboard anywhere in the app. Its `PrismKeyboardInset` carries the `height` in
logical pixels, updated on every frame of the keyboard animation, and
`settled`, which turns true once the height has held for
`PrismKeyboardInset.settleDelay`. Rebuild from it with a
`ValueListenableBuilder`, or listen to act once the keyboard stops moving:

```dart
@override
void initState() {
  super.initState();
  PrismPlatform.keyboard.addListener(_onKeyboard);
}

void _onKeyboard() {
  if (_focusNode.hasFocus && PrismPlatform.keyboard.value.settled) {
    PrismScaffold.ensureVisible(
      context,
      alignment: 0.05,
      duration: const Duration(milliseconds: 300),
    );
  }
}

@override
void dispose() {
  PrismPlatform.keyboard.removeListener(_onKeyboard);
  super.dispose();
}
```

One window observer serves every listener, and it goes away with the last
one. Reading `value` with no listener returns the current height as settled.
To keep layout clear of the keyboard and bars together, read
`PrismScaffold.chromeInsetsOf(context)` instead.

Pass the `PrismTabBar` itself as `tabBar`: the sidebar, `tabBarSearch` and
`tabBarAccessory` read its tabs. To put your own widget around the bar, for
example to animate or measure it, use `tabBarBuilder`:

```dart
PrismScaffold(
  tabBar: PrismTabBar(tabs: tabs, selectedIndex: index, onSelected: select),
  tabBarBuilder: (context, tabBar) => MyBarEffect(child: tabBar),
  body: body,
)
```

The builder wraps the bar wherever the scaffold draws it as a bar or rail. The
sidebar lists the tabs without it.

Set `tabBarPlacement: PrismTabBarPlacement.sidebar` to list a
`PrismTabBar`'s tabs in a leading sidebar while the window has regular
width, such as the unfolded iPhone Duo. Apple suggests it for
information-dense apps. The sidebar is a frosted glass panel over full-width
content. Its toggle slides it away while the content reflows into the space,
with the native spring; a toggle that materializes at the top leading corner
brings it back. Both toggles sit at the top of the navigation bar, 20 points in
from their edge, so the button keeps its height as the sidebar hides and shows.
The rows scroll under the home indicator and the last one rests above it. As
natively, the tabs stay out of the tab bar and rail while the sidebar is hidden. Reduce Motion skips the slide. Regular width comes from
UIKit's size class on iOS 27.1, or a 700 pt window elsewhere.

### Content under glass

A `body` fills the window and the toolbar, tab bar, rail and `bottomBar` float
over it. The space they cover reaches the body as `MediaQuery.padding`. A
vertical `ListView` or `GridView` with no `padding` turns its top and bottom
into scroll padding, so the first and last items rest clear of the bars and
scroll under them.

An explicit `padding` replaces those insets: the first row starts under the
toolbar and the last ends under the tab bar or `bottomBar`. Add your padding to
the published one, read from a context inside the body. The page's own
`context` sits above the scaffold and sees only the window's insets.

```dart
PrismScaffold(
  title: const Text('Maya'),
  bottomBar: composer,
  body: Builder(
    builder: (context) => ListView(
      reverse: true,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12) +
          MediaQuery.paddingOf(context),
      children: newestFirst,
    ),
  ),
)
```

- Adding all four sides also keeps rows beside a side rail; a list with no
  `padding` applies only the top and bottom.
- `reverse: true` keeps top and bottom physical: the newest message, at index
  0, rests above the composer, and the oldest stops below the toolbar.
- Host a composer in `bottomBar` with its own horizontal padding. The scaffold
  sizes the bar to its content, keeps it above the keyboard and adds its height
  to the body's bottom padding, so a `PrismTextField(minLines: 1, maxLines: 5)`
  that grows, or a keyboard that opens, pushes the messages up rather than
  covering them.
- An explicit `padding` leaves the insets in the rows' `MediaQuery`; give a
  nested scroll view `padding: EdgeInsets.zero` so it does not add them again.

`slivers:` avoids the arithmetic for ordinary pages: the scaffold applies the
insets on all four sides, and a `SliverPadding` adds to them instead of
replacing them. Use `body` when the scroll view must be your own, such as a
reversed list. The showcase's Conversation page combines a reversed list, a
growing composer and a row of colour that passes under both bars.

`Scrollable.ensureVisible` aligns a widget with the viewport's edges, which in
a scaffold lie under the bars. `PrismScaffold.ensureVisible(context,
alignment:, duration:, curve:)` scrolls the nearest scroll view the same way
but measures `alignment` between the scroll view's top and bottom padding: 0
puts the widget's top just below the top bars and accessory, 1 puts its bottom
just above the bottom bar, tab bar or keyboard, and 0.5 centres it in the
space between. It returns when the scroll ends, does nothing when the widget
is already in place, and matches `Scrollable.ensureVisible` in a scroll view
with no padding or one that does not scroll downward.

### Your own sheets, dialogs and bars

`PrismSystemChrome` exposes what UIKit reports, so screens that don't use
the scaffold can follow it too. Put it in your app's builder:

```dart
CupertinoApp(
  builder: (context, child) => PrismSystemChrome(child: child!),
  home: const Home(),
)
```

- Dialogs, popup menus and modal sheets then avoid an active fold: it is added
  to `MediaQuery.displayFeatures`, which Flutter's routes and
  `DisplayFeatureSubScreen` already respect.
- `PrismSystemChrome.of(context)` returns a `PrismSystemChromeData`:
  `verticalBarEdge` (left, right or null), `hasVerticalBar`, and the
  `occlusions` (status bar, camera) and `divisions` (fold) as
  `PrismReservedRegion`s with a frame, interactive margins and an `active`
  flag. Use them to place custom bars or sheet controls on the same edge as the
  system's vertical bar and below the status bar. `layoutMargins` is the
  window's minimum leading and trailing layout margin (UIKit's
  `systemMinimumLayoutMargins`): 16 points on a 402-point iPhone, 20 on the
  folded iPhone Duo, and 16 when the platform reports none. Page titles sit on
  its leading side.
- `PrismSystemChrome.listenable` gives the same report outside widgets.
- `PrismSystemChrome.deviceGlassTintAmount` is the device's Liquid Glass
  setting (0–1, null where iOS has none). Glass follows it already; read it to
  match your own surfaces, or override it with `PrismThemeData.glassTint`.
- `PrismSystemChrome.reduceTransparency` is the device's Reduce Transparency
  setting, on every iOS version. Glass turns opaque while it is on; override
  it with `PrismThemeData.reduceTransparency`.
- A `PrismScaffold` inside a sheet lays out its own rail too.
- `PrismSystemChromeScope` replaces the report for a subtree that pretends to
  be another window; see [Adaptive layout](#adaptive-layout).
- To keep interactive content off a bent fold, read
  `MediaQuery.displayFeaturesOf(context)` for a feature in
  `DisplayFeatureState.postureHalfOpened` and lay out on either side of its
  bounds. The showcase's `PageLayout` keeps its column on the wider side
  of the fold this way. Scrolling content may cross the fold.

The report is null on other platforms, before iOS 27.1 and without the plugin.

To keep horizontal bars for a screen better served by them, such as a
full-screen video player, use the package's native Flutter view-controller subclass and call
`PrismSystemChrome.setVerticalBarBehavior(PrismVerticalBarBehavior.disabled)`.
It returns false where it can't apply. Apple asks that this be a stable choice,
not one that changes as people navigate.

## Toolbar composition

`PrismToolbarItem` renders its label when `icon` is omitted. Native menus use
`.menu`; `.custom(child: ...)` hosts app-owned input without a second gesture or
semantics owner. Custom content has no additional glass unless placed inside an
explicit `PrismToolbarGroup`. `extent` sets its main-axis extent inside a group;
ungrouped custom content may size intrinsically.

`PrismScaffold.toolbar` and `PrismSliverAppBar.toolbar` accept
`List<PrismToolbarContent>`. Items default to the top trailing region. Set
`placement` to `topLeading`, `principal`, `bottomLeading`, `bottom` or
`bottomTrailing`. Principal content replaces the inline title while the large
title remains independent. Bottom regions form a window footer in a scaffold;
in a sliver app bar they form a pinned row below the accessory. In a
scaffold's footer, `bottom` content sits on the window's center whatever the
leading and trailing groups beside it take, and those groups keep the native
bottom toolbar's 28-point side margin, clear of the display's rounded corners.
The floating tab bar keeps its own measured 21-point margin at the sides and
bottom.

Consecutive loose actions share one capsule. `PrismToolbarGroup(items: [...])`
starts a separate capsule, with an optional local `style`. A
`PrismToolbarItem(prominent: true)` action, such as Done or Add, always stands
alone in a capsule of tinted glass, like a native `.glassProminent` bar button.
`role: PrismButtonRole.confirm` gives an item that look by meaning; `prominent`
is the look alone, so `prominent: true, role: PrismButtonRole.destructive`
makes a prominent red action. It splits the loose run or
group it is declared in, and the items before and
after it form their own capsules, in every placement including the rail. It is
tinted with the theme accent and draws a white glyph, as a prominent
`PrismButton` does; the theme's `PrismButtonStyle.tintColor` and
`foregroundColor`, then the toolbar style's `glass` tint and `foregroundColor`,
then the item's `foregroundColor` override them. On the page, a prominent
capsule that joins or leaves beside glass of another tint materializes in
place, and one that takes another's place changes tint at once. Across a route
transition it grows out of, merges with and morphs into that glass, and its
tint fades as it moves. An item with
`role: PrismButtonRole.close` and no icon shows the close glyph, a
`destructive` one draws the system red (white on a red capsule when
prominent), and `cancel` keeps the regular look. A confirm item with a text
label stays a text capsule, so on the iPhone Duo it stays in the top bar like
other text items. `PrismToolbarItem(sharedBackground: false)` takes an item,
such as an account avatar, off the glass, as SwiftUI's
`sharedBackgroundVisibility(.hidden)` does: it splits the capsules around it
like a prominent item and keeps a standalone item's slot, hit area, badge and
semantics, but draws no glass. Its icon may be larger than a glyph, up to the
slot's inner extent. It does not take part in route transitions, so a toolbar
holding one slides with its page. Fixed and flexible
`PrismToolbarSpacer`s separate capsules; flexible space uses a bounded main axis
and collapses under unbounded constraints. A standalone toolbar respects list
order and ignores placements. Long intrinsic toolbars scroll along their axis.
Give stateful custom entries a stable `key` when reordering them.

See the [1.0 migration guide](../migration-1.0.md) for API changes.

### Overflow

A scaffold's toolbars fold the items they have no room for into a "More" menu,
as native toolbars do. By default they fold only as many as they must, from the
end.

- The top bar leaves room for its leading controls and a short title. "More"
  takes the next place in the last group's capsule.
- The bottom toolbar folds into a "More" button of its own beside its items.
- The iPhone Duo rail has one "More" for its top and bottom items, and folds the
  bottom ones first. The tab bar never folds.

A standalone `PrismToolbar` and `PrismSliverAppBar` scroll instead.
`PrismToolbarItem(overflow:)` changes that per item, after SwiftUI's
`visibilityPriority(_:)` and `ToolbarOverflowMenu`:

- `PrismToolbarOverflow.priority(n)`: lower priorities fold first and equal
  ones from the end. `PrismToolbarOverflow.automatic` is priority 0.
- `PrismToolbarOverflow.never`: the item stays in the bar. If the remaining
  items still do not fit, the toolbar scrolls.
- `PrismToolbarOverflow.always`: the item only appears in the overflow menu, in
  every layout. Any toolbar, including a standalone `PrismToolbar`, ends with a
  "More" item when it has such items.

`PrismScaffold(overflowMenu: [...])` adds menu-only elements, such as
`PrismMenuSection`s and `PrismMenuDivider`s, after the folded items; any element
keeps the "More" item in the trailing toolbar. Folded items keep their label,
enabled state, selection (a checkmark) and destructive role, and a folded menu
item becomes a submenu whose choices still reach its own `onSelected`. Name the
item with `PrismScaffold.overflowLabel` and replace its glyph with
`PrismToolbarStyle.overflowIcon`. Custom items never fold.

```dart
PrismScaffold(
  toolbar: [
    PrismToolbarItem(
      icon: const Icon(CupertinoIcons.share),
      label: 'Share',
      onPressed: share,
      overflow: const PrismToolbarOverflow.priority(1),
    ),
    PrismToolbarItem(
      label: 'Archive',
      onPressed: archive,
      overflow: PrismToolbarOverflow.always,
    ),
  ],
  overflowMenu: [
    PrismMenuSection(children: [
      PrismMenuAction<void>(title: 'Export', onSelected: export),
    ]),
  ],
  body: body,
)
```

### Shared capsule

```dart
PrismToolbar.group(
  style: const PrismToolbarStyle(
    size: PrismToolbarSize.navigation,
    spacing: 10,
    iconSize: 24,
  ),
  items: [
    PrismToolbarItem(label: 'Previous', icon: const Icon(CupertinoIcons.chevron_left), onPressed: previous),
    PrismToolbarItem(label: 'Next', icon: const Icon(CupertinoIcons.chevron_right), onPressed: next),
  ],
)
```

Navigation/bottom presets are 44/48 points high. Style can override height,
inset, spacing, shapes, colors, material and motion. Each item has its own extent,
key, selected flag and optional literal foreground. A group with one item and
an icon and no explicit `extent` is a circle as tall as the bar (44 or 48 points), like a lone
native bar button; give the item an `extent` to keep a wider capsule. Narrow groups scroll rather
than shrink icons. Direct `size` wins over the theme, even when explicitly bottom.
Null callbacks disable individual actions; menu items use `enabled: false`.

Items may come and go: an item added to `items` materializes in while the
capsule widens, and a removed one leaves the same way. Items are matched by
`key`, else by `label`. An empty list materializes the whole capsule away and
draws nothing, so a list whose items all depend on state is fine. In an action-only
toolbar, regrouping the same ordered actions updates horizontal bars at once.
On the vertical rail, a new capsule materializes around its action and a
rejoining capsule grows as the action enters. Only one copy of each action is
drawn. Use keys or distinct labels to identify actions. Toolbars containing
spacers or unidentified custom content use the regular insertion and removal
transitions.
`PrismToolbarStyle.itemTransition: PrismTransition.identity` swaps at once, as
Reduce Motion does; `itemTransitionStyle` sets the springs.

A capsule added to a toolbar grows from the nearest existing capsule and
shrinks back into it when removed. With no neighbor it materializes in place.
Keep an explicit group key when its items and position can both change.

`PrismScaffold` carries its top action capsules through ordinary page pushes
and pops. A surviving capsule anchors new and departing glass, including an
existing Back button on the Duo rail. Inside a capsule that stays, a glyph
that leaves shrinks to 0.2 scale about its centre and fades, a glyph that
arrives grows from 0.2 scale at its final centre, and the capsule bulges about
16 points wider and 1.2 times taller before settling with a small undershoot;
an identical capsule does not change. A capsule with no counterpart and no
neighbour materializes from, or dematerializes to, 1.2 times its height and up
to 16 points of extra width in place. These run on the springs measured from
UIKit and on their own clock from the start of the transition, so a longer or
shorter route animation does not stretch them. The leading capsule flies the same way: a leading
item and the Back button share one capsule at the leading edge, so the item's
glyph leaves and the chevron arrives inside it, and back on pop. With no
leading item on the page below, the Back button materializes in place on push
and dematerializes on pop instead of sliding with its page. The effect applies
to standard icon and text actions and to a `PrismBackButton`, back or close,
on full opaque pages; dialogs, sheets, fullscreen dialogs and routes
without a transition never take part. An action's badge rides with its item:
the same badge on both pages moves with the glyph, and a badge on one page
only, or a different badge, fades out or in with the glyph swap. A
`PrismToolbarItem.custom` or an item off the shared background
(`sharedBackground: false`) keeps its whole toolbar sliding with its page.
Under Reduce Motion the items still stay
in place and cross-fade at a fixed size, with no scale or bulge; a capsule
that changes width springs to it at its own height.

A scaffold that changes its toolbar in place, such as one scaffold hosting
every tab, keeps the same toolbar whether or not its new items can fly, so
items that arrive or leave animate inside the bar as they do on any update.

A glyph may be any widget, including an app's own icon widget that reads
`IconTheme`; the flight draws a second copy of it under the same inherited
themes, so it must not carry a `GlobalKey`. An `Icon` is the same glyph on two
pages when its `IconData` matches. A keyed custom glyph is the same when its
type and key match, and an unkeyed one when its type matches on the same item
(the item's key, else its label). An unkeyed glyph that changes on one item
switches halfway through the flight instead of swapping, so key stateless custom
glyphs by what they show (for example with a `ValueKey` of the symbol they draw).
For a **stateful** custom glyph that plays its own in-place animation on toggle
(such as a bell that rings when enabled), leave its widget key stable and pass
`glyphId` on `PrismToolbarItem`, `PrismToolbarItem.menu` or `PrismBackButton`:

```dart
PrismToolbarItem(
  label: 'Alerts',
  icon: RingingBell(on: alertsOn),
  glyphId: ('alerts', alertsOn),
  onPressed: toggleAlerts,
)
```

Because `glyphId` drives route flights without changing the glyph's widget key,
toggling `alertsOn` keeps the bell's `State` mounted so its animation plays in
place, while pushing between pages with different `alertsOn` values still swaps
the glyphs cleanly in flight.

The bottom bar flies the same way when it is made of toolbar items (the
`bottomLeading`, `bottom` and `bottomTrailing` placements) and `bottomBar` is
empty or a `PrismToolbar` of standard items. Its capsules stay in place across
a push or pop: an identical item keeps its capsule and cross-fades its glyph
through 0.7 scale, a changed item swaps glyphs at 0.2 scale in a bulging
capsule, and a bottom bar on one page only materializes or dematerializes in
place. Any other `bottomBar` widget slides with its page.

During an interactive back swipe the bar items of the page being swiped away
stay in place at full opacity and size; only a capsule that also exists on the
page below moves, about half the swipe's progress toward its place there, its
glyphs riding with it, and a capsule that will merge into a neighbour moves
toward it so the group's liquid merge joins them. Releasing to complete the
pop runs the morph above from that geometry; releasing to cancel returns the
capsules with the page. A morph still running when the route animation ends
finishes over the resting bar, which stays tappable underneath.

The flight runs between two opaque `PageRoute`s of one navigator that has a
`HeroController`, as Flutter's `Hero` does. A route that is not a `PageRoute`
(a custom `ModalRoute` that expands a card into a page, for example), a
dialog, a sheet or a route without a transition never takes part, and its
toolbars move with its page. A nested navigator, such as one per tab, has no
`HeroController` unless the app gives it one: pass `HeroController()` in its
`observers` or wrap it in `HeroControllerScope` to fly its toolbars too.

An app that animates whole pages as still images should use
`PrismTransitionSnapshot` rather than a bare `SnapshotWidget` so Liquid Glass
surfaces sample their backdrop in the capture's coordinate space rather than
the displaced screen coordinates. When snapshotting a page across a push/pop
transition, the toolbar can still appear doubled or missing because the Hero
flight hides the page's own toolbar while it draws the travelling one. Wrap
those pages in `HeroMode(enabled: false)`: every flight slot (leading,
trailing, rail and bottom) is then off for the subtree, and its toolbars slide
with the page as before.

Several capsules in one bar are one `PrismToolbar`, with typed content
laid out with style `groupSpacing` (default 12) between them. An empty group can
reserve its place in the content list while its capsule is hidden:

```dart
PrismToolbar(
  size: PrismToolbarSize.navigation,
  content: [
    PrismToolbarGroup(items: [if (hasSuggestions) suggestionsItem]),
    PrismToolbarGroup(items: [sortItem, moreItem]),
  ],
)
```

## Platform and fold state

`PrismPlatform` reports what the host device says about itself. Values arrive
from the platform after launch, so read the listenables rather than caching.

```dart
ValueListenableBuilder<PrismOSVersion?>(
  valueListenable: PrismPlatform.iosVersion,
  builder: (context, version, _) =>
      Text(version?.isAtLeast(27, 1) ?? false ? 'Rail ready' : 'Classic bars'),
)
```

- `iosVersion`, `isIOSAtLeast`, `hasNativeLiquidGlass` and
  `supportsVerticalBars` answer capability questions; `Prism.isShaderSupported`
  says whether the renderer can run the glass shaders.
- `systemChrome` is the live `PrismSystemChromeData`: size classes, vertical
  bar edge, reserved regions, `hasHinge` and `posture`.
- `hingeAngle` is a separate listenable in degrees, 0 closed and 180 flat. Use
  it for per-frame effects; drive layout from `posture` and size classes, which
  do not change while the angle sweeps.

Hinge state comes from UIKit's `UIHingeInteraction` on iOS 27.1 and later. On
every other device `hasHinge` is false, `posture` is null and `hingeAngle`
stays null. Liquid Prism does not publish the fold into
`MediaQuery.displayFeatures` beyond what `PrismSystemChrome` already does for
an active division.

## Chrome layout overrides

`PrismNavigationBarStyle.titleAlignment` supports automatic, leading, center and
trailing alignment. `controlRowHeight` sets the minimum row height (44 by default),
`contentPadding` adds directional insets inside the safe area, and
`largeTitleExtent` replaces the typography-measured expanded row height.
`gutter` sets how far the inline and large titles stay from the bar's edges,
for example to line them up with page content. By default they sit on the
window's leading layout margin (`PrismSystemChromeData.layoutMargins`), as
native titles do: 16 points on iPhone, 20 on the folded iPhone Duo; sheets keep
16. Controls keep the measured
16-point edge, so move them with `contentPadding`. These fields apply to both
scaffold and sliver app bars.

Centered scaffold titles use the content area's center, shifting only as far as
needed to fit between the visible controls. A window's corner status-bar region
still bounds top-row controls, but does not move a sheet title below that region.

Pass `titleMenu: PrismMenu(...)` and `onTitleMenuSelected` to `PrismScaffold`
or `PrismSliverAppBar` for SwiftUI's `toolbarTitleMenu`. The inline title gains
the native indicator, a chevron in a filled circle 8 points after the text, and
opens the menu on tap. Title and indicator are centred, aligned and truncated
as one unit, and VoiceOver reads the title as a heading button. As natively,
the large title shows no indicator and does not open the menu. A `PrismTitle`
or principal toolbar title keeps its own content and ignores `titleMenu`.

`PrismScaffoldStyle`, through scaffold `style` or theme `scaffold`, controls
`tabBarMargin`, `tabBarAlignment`, `tabBarMaxWidth`, `bottomBarMargin`,
`bottomBarAlignment` and `bottomBarMaxWidth`, as well as the page
`backgroundColor` and the status bar's `systemOverlayStyle` and
`setsSystemOverlayStyle`. Margins replace the corresponding
package gaps; explicit zero is respected. Bottom content stays above the keyboard
or bottom tab dock. Cross-axis alignment determines where a compact bar sits.

`PrismTabBarPlacement.top`, `.bottom`, `.leading` and `.trailing` explicitly dock
tabs. Leading/trailing follow RTL and use vertical bars. `.automatic` preserves
system rail behavior; `.sidebar` keeps the existing adaptive sidebar. Body and
scroll-edge insets follow the dock. Bottom tabs hide while the keyboard is open;
top and side docks remain visible. Compact sizing remains the default.
`PrismTabBarSizing.fill` fills a bounded main axis; under unbounded constraints it
uses compact sizing. Vertical labels default to hidden but honor explicit
`labelBehavior`.

### Scaffold lab

The showcase's Scaffold Lab keeps its common heading, scroll behavior, accessory,
edge and action controls at the top. Expand the advanced sections to override:

- All `PrismNavigationBarStyle` fields: alignment, minimization and restoration,
  safe-area adjustment, geometry, four title/subtitle typography styles, reveal
  and hide springs, fade timing/curve, and title-capsule styling.
- `PrismScaffoldStyle` dock fields: tab and bottom-bar alignment, margins and width.
- All `PrismScrollEdgeStyle` fields, including material fade and edge motion.
- Title compositions, custom/implicit leading, trailing content, toolbar regions,
  tabs and dock placement, background, keyboard avoidance, RTL, body/sliver mode,
  nested scroll notification depth, and standalone `PrismSliverAppBar`.

Numeric overrides are disabled initially, preserving inherited/native values.
Switch an override off to clear it, or use **Reset to native defaults**. The
sheet button exercises the same page inside a sheet. Body mode owns its scroll
view and safe-area padding; refresh and custom scrolling headers use sliver mode.
The global showcase settings continue to control appearance and glass quality.

Large navigation titles scroll with the content and fade out over 200 ms with
ease-in-out when replaced. They do not receive the compact title’s blur or
15-point translation. The compact title uses its separate reveal/hide motion.
On a bar with no large title or header, a `title` and `subtitle` that appear
or go away use that same reveal and hide motion in place; under Reduce Motion
they appear and leave at once.
A custom `header` is ordinary scrolling content and has no added exit animation;
its disappearance triggers the compact title. See
[the navigation bar spec](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/navigation_bar_spec.json)
for native capture details.
