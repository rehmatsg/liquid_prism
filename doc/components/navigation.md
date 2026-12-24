# Navigation, tab bars & scrolling pages

Tab bars (including prominent/search tabs, minimization, and accessories), scrolling scaffolds, and sliver app bars. See the [component guide index](../components.md) for imports and theme/style precedence.

## Tab bars

```dart
PrismTabBar(
  selectedIndex: selectedTab,
  onSelected: (next) => setState(() => selectedTab = next),
  tabs: const [
    PrismTab(label: 'Home', icon: Icon(CupertinoIcons.house)),
    PrismTab(label: 'Saved', icon: Icon(CupertinoIcons.bookmark)),
  ],
  style: const PrismTabBarStyle(labelBehavior: PrismTabLabelBehavior.selected),
)
```

The default compact housing uses the widest measured label, with an 86-point
minimum tab spacing and 32 points of label breathing room. Tune those with
`minimumTabWidth` and `labelPadding`; use `sizing: PrismTabBarSizing.fill` to fill a bounded parent.
Hidden labels still have accessibility names. `selectedIcon` accepts custom
selected artwork, shown for the selected tab and for any tab seen through the
moving pill. While the pill is held or moving, the bar builds a display-only
selected copy of every tab for the inside of the pill, so a stateful icon can
briefly have two instances. Keep custom icon widgets free of repaint boundaries.

A touch anywhere on the bar claims the pointer and moves the pill to that tab.
A drag at any angle, or a quick flick without a hold, then moves the pill along
the bar and commits the projected tab on release; an enclosing scroll view does
not take it. A cancelled pointer commits nothing. Inside a `PrismScaffold`,
tapping the selected tab again notifies `PrismTabReselection.maybeOf(context)`,
which `slivers` pages use to scroll back to the top and apps can listen to for
actions such as focusing a search field.

Housing material/motion, layout, typography, colors, contours, haptics and independent resting selection
blur are customizable. `lens` customizes the lifted face; `refractContent: false`
or `contentRefraction: 0` disables glyph refraction. `contentDepth` adjusts its
rim region (native defaults 14 displacement / 11.2 depth). `rimRefraction`
(0–2, default 1) scales the held pill's dispersion, which splits its view of the
housing into colour, and the glint inside its contour that keeps the pill
visible on a dark housing; 0 turns both off. Style `motion` is
`PrismMotion` for travel, press scale and projection; native lift/flex defaults
remain calibrated separately. Safe-area positioning belongs to the parent.

### Prominent tab

```dart
PrismTab(
  label: 'Compose',
  icon: Icon(CupertinoIcons.square_pencil),
  role: PrismTabRole.prominent,
)
```

In a scaffold whose window is short (a landscape iPhone), the bar is 44 points
tall with each label beside its icon, 38 points from the window's side edges.
A shut iPhone Duo held sideways gets a 44 point wide rail. Every tab still has
the same width, that of the widest one.

A tab with `role: PrismTabRole.prominent` leaves the housing and becomes a
separate glass circle after it, on the trailing side, as UIKit's prominent tab
does. It keeps its index in `tabs`, and `selectedIndex`, `onSelected` and
`onLongPressed` work as for any tab, so the app decides what selecting it does.
At most one tab may have each role.

- Horizontal bar: the circle is the bar's height (62 points by default). In a
  scaffold the housing keeps to the leading edge of the bar's room and the
  circle to the trailing one. Three or more tabs fill the space between, up to
  8 points from the circle; two keep their own width. A bar outside a scaffold
  keeps the circle 8 points after the housing.
- Vertical bar (the iPhone Duo rail): the circle is the rail's width (48) and
  sits 12 points below the rail. The rail keeps its length, so in the scaffold
  it moves up by 60 points.
- The circle shows the icon only; the label stays its accessible name. The
  sidebar lists the tab as an ordinary row.
- The pill never travels to the circle, and a drag along the housing never
  selects it. Pressing the circle scales it like a glass button and dims its
  glyph until the finger lifts; selecting it fades the pill out where it is
  over 0.25 s, and the glyph takes the selected colour. Selecting a tab
  afterwards fades the pill in at that tab, lifted, and settles it. Reduce
  Motion skips the press scale and the fades.
- `PrismTabRole.search` is laid out as an ordinary tab while the bar is at
  rest, and moves to the trailing circle while it is minimized. In a scaffold
  with `tabBarSearch` it is the circle at rest too (see
  [Search tab](#search-tab)).

### Minimized tab bar

```dart
PrismScaffold(
  tabBarMinimizeBehavior: PrismTabBarMinimizeBehavior.onScrollDown,
  tabBar: PrismTabBar(
    tabs: tabs,
    selectedIndex: selected,
    onSelected: select,
  ),
  slivers: slivers,
)
```

`tabBarMinimizeBehavior` collapses the scaffold's bottom tab bar to its
selected tab while the page scrolls, as UIKit's `tabBarMinimizeBehavior` does
on the iPhone. The default, `never`, keeps the bar as it is.

- It minimizes after 65 points of scroll in the chosen direction within one
  drag, while the finger is still down. Shorter drags do not add up.
- It restores when the person taps the minimized tab, when the status bar
  scrolls the page to the top (as that scroll starts), and when a scroll back
  reaches the content's top edge. A scroll back that stops short of the top
  leaves it minimized. `onScrollUp` mirrors the trigger and restores at the
  bottom edge.
- The housing morphs into a 48 point circle that shows only the selected
  tab's icon (its selected icon, in the selected colour) at the bar's leading
  end, on the spring UIKit's morph uses, which passes the circle's size
  slightly before settling; the other tabs shrink into it, fading and
  blurring. The selection pill is the circle while minimized and grows back
  into the selected tab's pill. Tapping the minimized tab presses it like a
  glass button, and the bar grows back from the pressed size without a
  bounce. A prominent tab's circle shrinks to 48
  points at the trailing end. Both circles sit inside the resting bar on its
  centre line, at its ends. In a scaffold, when the bar spans its whole row
  (the window less the bar's side margins, as on the iPhone) they are inset
  by (bar height - 48) / 2, which puts them 28 points from the window's
  edges; when the bar is narrower and centred (the 400 point bar on the open
  iPhone Duo, or a compact bar with few tabs) they are flush with its ends.
  A bar outside a scaffold always takes the inset. Right-to-left layouts
  mirror them. The bar keeps its size, so the body's bottom inset does
  not change.
- A `PrismTabRole.search` tab leaves the housing and becomes the 48 point
  trailing circle while minimized, unless a prominent tab has the circle.
  Tapping a minimized trailing circle selects its tab and restores the bar.
- If the prominent tab is selected, the leading circle shows the last
  ordinary tab that was selected.
- The minimized tab is one button named by the tab's label with the value
  `PrismLocalizations.collapsedTabBarValue` ("Collapsed"). The hidden tabs
  leave the semantics tree and focus order.
- Reduce Motion switches between the states without the contraction.
- The scaffold drives only a bottom bar. The rail (the iPhone Duo's vertical
  bar), the side and top docks and the sidebar never minimize on scroll, and a
  vertical bar ignores `minimized`, as native does.

Outside a scaffold, set `PrismTabBar.minimized` yourself and restore the bar
in `onExpand`, which is called when the minimized tab is tapped. The scaffold
drives the same state for the bar you hand it.

### Search tab

```dart
PrismScaffold(
  tabBar: PrismTabBar(
    tabs: [
      ...tabs,
      PrismTab(
        label: 'Search',
        icon: Icon(CupertinoIcons.search),
        role: PrismTabRole.search,
      ),
    ],
    selectedIndex: selected,
    onSelected: select,
  ),
  tabBarSearch: PrismTabBarSearch(
    controller: query,
    placeholder: 'Search',
    onSubmitted: submit,
  ),
  body: results,
)
```

`tabBarSearch` turns the search tab into a search field above the keyboard, as
UIKit's tab view does with search tab selection activation on iOS 27. It needs
a `PrismTabRole.search` tab in a `PrismTabBar` (a debug assert checks this).

- At rest the search tab is the trailing circle, icon only, with the same
  geometry as a prominent tab: the bar's height, at the trailing edge of a
  bottom bar, or the rail's width, 12 points below the rail. It is not
  part of the pill's travel or the tab drag.
- Selection stays with the app. Tapping the circle calls `onSelected` with the
  search tab's index, and search is open exactly while that tab is selected.
  The scaffold remembers the last other tab that was selected (the first
  ordinary tab if the app starts on the search tab) and closing calls
  `onSelected` with it.
- Opening focuses the field, so the keyboard comes up. The search circle's
  glass grows into the field, its glyph travelling to the field's leading
  magnifier while the placeholder and a 48 point close button fade in. On a
  bottom bar the housing contracts, fading, to the 48 point tab circle of the
  minimized bar at the bar's leading end, in step with the field. Both follow
  one progress: the keyboard inset as a fraction of its settled height (the
  first time, the keyboard's measured curve), or that curve alone without a
  software keyboard. The field's bottom edge stays 8 points above the
  keyboard on every frame, read from `MediaQuery.viewInsets` in the same
  layout. Closing is the reverse, in step with the keyboard going down: the
  field shrinks back into the circle, fading its text and close button, and
  is the circle again on the frame the keyboard is down, while the bar grows
  back.
- Above the keyboard the field, an 8 point gap and the close button form one
  group. It fills a narrow window less its margins (8, 490, 330 x 48 plus the
  button at 346 on a 402 point iPhone window) and is centred at a share of a
  wider one: 82% on an upright open iPhone Duo, 68% on a landscape iPhone or a
  sideways open Duo. On a half-folded Duo it keeps to the trailing side of the
  fold, and it stops short of the camera area.
- Without a keyboard the group, now with a 12 point gap, sits in the bar row
  after the tab circle, and at the trailing end of a wide one, where the tab
  circle moves to the leading end. With an accessory both stay in the bar's
  width.
- Between the two rows the group moves sideways as the keyboard lifts it.
- The close button is at the group's trailing end, on the left in
  right-to-left layouts.
- On the rail (the iPhone Duo's vertical bar) the rail stays and its pill is
  hidden while the search circle is selected, and fades back in at rest when
  search closes. The circle under the rail grows into the field the same
  way. The field and close button share the window's bottom row and rise with
  the keyboard the same way: 24, 318, 362 x 48 and the button at 394 on the
  folded Duo above a 304 point keyboard. On an open Duo the bottom row's group
  stays past the fold.
- The body's bottom inset is the keyboard's height while it is up, as for any
  keyboard.
- The close button, named `PrismLocalizations.cancelSearchButtonLabel`, and
  the collapsed tab circle both close search: the field loses focus, the
  keyboard goes down, and the previous tab is selected through `onSelected`.
  The field has no cancel button of its own. Text in the controller stays; the
  app owns it and can clear it in `onSelected`.
- If the keyboard goes away while the search tab stays selected, the field and
  the close button stay in the bar row (the circle's row on the rail) until
  the person taps the field again or closes search.
- Scroll minimizing is suspended while search is open. Tapping the search
  circle of a minimized bar opens search directly.
- A prominent tab always has the circle. With one, the search tab stays an
  ordinary tab and selecting it shows its page without a bottom field; give
  that page its own `PrismSearchField`.
- The top dock, the side docks and the sidebar show no bottom field: the
  search tab is an ordinary item there.
- Reduce Motion switches between the states without the travel.
- Pass a `PrismSearchController` as `controller` for tokens; `style` styles
  the field. Scopes are not offered on the bottom field.
- `suggestions` floats a list beside the field while it is edited; see
  [Search suggestions](forms_and_search.md#search-suggestions).

A page under the scaffold, including one in `tabs`, reads the search from
`PrismSearchState.maybeOf(context)`: `isOpen`, `isFocused`, `query`, and
`fieldRect`, the bounds of the field without its close button for content you
lay out yourself. `fill(text, submit: true)` searches for a text and `close()`
returns to the previous tab.

```dart
final search = PrismSearchState.maybeOf(context);
return search != null && search.isOpen && search.query.isEmpty
    ? const BrowseCategories()
    : Results(query: search?.query ?? '');
```

### Tab bar accessory

```dart
PrismScaffold(
  tabBarMinimizeBehavior: PrismTabBarMinimizeBehavior.onScrollDown,
  tabBarAccessory: Builder(
    builder: (context) => Row(
      children: [
        const Icon(CupertinoIcons.music_note),
        Expanded(
          child: Text(
            PrismTabBarAccessoryPlacement.of(context) ==
                    PrismTabBarAccessoryPlacement.inline
                ? 'Song'
                : 'Song by Artist',
          ),
        ),
        PrismButton(
          variant: PrismButtonVariant.borderless,
          label: 'Play',
          onPressed: play,
          child: const Icon(CupertinoIcons.play_fill),
        ),
      ],
    ),
  ),
  tabBar: PrismTabBar(
    tabs: tabs,
    selectedIndex: selected,
    onSelected: select,
  ),
  slivers: slivers,
)
```

`tabBarAccessory` shows any widget in a 48 point glass capsule that belongs
to the tab bar, as UIKit's tab view bottom accessory does on iOS 27, for
content such as a mini player. The scaffold draws the capsule with the tab
bar's glass and gives the child its bounds, label-coloured icons and text.
The child reads `PrismTabBarAccessoryPlacement.of(context)` to switch layouts
(`maybeOf` is null outside an accessory).

- On a bottom bar it is `expanded`: 8 points above the bar, as wide as the
  bar with its trailing circle (21, 735, 360 x 48 on a 402 point iPhone
  window; 400 points wide on the open iPhone Duo). The body's bottom inset
  grows by 56 points.
- While the bar is minimized it is `inline`: in the bar's row between the
  minimized tab circle and the trailing circle, 14 points from each, or
  ending at the trailing circle's outer edge when there is none (90, 798,
  284 x 48 with four tabs; 222 wide with a prominent tab). The body's bottom
  inset returns to the bar's own.
- The placement and the inset change in the frame the bar starts to
  minimize or restore. The capsule moves on its own native springs, started
  in the same frame as the bar's morph: minimizing, its width first and its
  drop into the row 0.03 s later; restoring, its rise first and its width
  0.05 s later. It is drawn under the tab bar, so where the two meet during
  a restore the bar's tabs stay on top, and it never touches the circles.
- While `tabBarSearch` is open it stays `expanded`, 8 points above the bar's
  row and inset to the minimized circles' edges (28, 742, 346 x 48 on the
  iPhone), under the keyboard.
- On the rail (the iPhone Duo's vertical bar) it is always `expanded`, in the
  content column at the row of the rail's bottom circle, 50 points from the
  content's outer edge and 42 from its edge at the rail (50, 606, 290 x 48
  folded; 50, 597, 775 x 48 open in landscape), and the body's bottom inset
  is 72. While search is open it sits 56 points higher, above the field's
  starting row.
- With the tabs in the sidebar, in a top or side dock, or without a tab bar,
  it sits at the bottom of the content column with the bottom bar's margins,
  at most `PrismScaffoldStyle.tabBarMaxWidth` wide. Native does not show
  this case on the iPhone or the iPhone Duo; the layout is Prism's choice.
- It hides with the bottom bar while a software keyboard is up.
- Reduce Motion switches between the placements without the travel.

Scaffolds without `tabBarAccessory` lay out exactly as before.

### Hosting tabs

Pass the tabs' pages as `tabs:` and one scaffold hosts them all, keeping
each alive. The scaffold shows the page at the tab bar's `selectedIndex`, so
the selection stays with the app or its router; each page declares its own bar
with a `PrismScaffold` at its root:

```dart
PrismScaffold(
  tabBar: PrismTabBar(
    selectedIndex: selected,
    onSelected: (index) => setState(() => selected = index),
    tabs: const [
      PrismTab(label: 'Inbox', icon: Icon(CupertinoIcons.tray)),
      PrismTab(label: 'Settings', icon: Icon(CupertinoIcons.gear)),
    ],
  ),
  tabs: const [InboxPage(), SettingsPage()],
)

class InboxPage extends StatelessWidget {
  const InboxPage({super.key});

  @override
  Widget build(BuildContext context) => PrismScaffold(
    title: const Text('Inbox'),
    largeTitle: const Text('Inbox'),
    toolbar: [PrismToolbarGroup(items: [compose])],
    onRefresh: inbox.reload,
    slivers: [inboxList],
  );
}
```

- **Lazy, then kept alive.** A page is built the first time its tab is
  selected, never before, so a page that records what it showed on load
  records nothing until it is opened. After that it stays mounted. Hidden
  pages are offstage with their tickers and focus off, and their scroll views
  never move the bar.
- **One bar, declared by the page.** The page's scaffold draws no frame of its
  own inside the host. It hands the host its title, subtitle, large title or
  header, title menu, toolbar and overflow menu, leading and trailing content,
  accessory, bottom bar, navigation bar style, background, scroll edges, pull
  to refresh and `historyTitle`, and the host follows its `scrollController`
  and `scrollDepth`. The same page outside a host is an ordinary scaffold, so
  a test can pump one tab alone.
- **The host keeps the shared chrome:** the tab bar and `tabBarBuilder`,
  `placement`, `tabBarPlacement` and the sidebar, `tabBarSearch`,
  `tabBarAccessory`, `tabBarMinimizeBehavior`, toasts, `style`, `sheet`,
  `resizeToAvoidBottomInset` and `automaticallyImplyLeading`. A page whose
  root is not a scaffold takes the host's own page fields.
- **Switching changes the bar in place.** Toolbar items morph between the
  tabs' actions, titles fade in and out, and the tab bar stays put with its
  selection lens. Opening a page from a tab still carries the tab's toolbar
  into the new page's bar.
- **Each tab keeps its state.** The scroll edge, title collapse, hidden bar
  and minimized tab bar return with the tab, on the frame it shows. A refresh
  stays with the tab that started it: it keeps running while the tab is
  hidden, its spinner is back when the tab returns, and its haptic plays only
  if the tab shows when it ends. A tab's `refreshController` refreshes that
  tab, shown or not.
- **Reselection is per tab.** Tapping the selected tab notifies
  `PrismTabReselection.maybeOf(context)` inside that tab only.
- **Timing.** Switching to a tab that has been built shows its bar on the
  same frame. A page passed to `tabs` as a `PrismScaffold` itself is always
  known on time. A page that builds its scaffold further down, such as behind
  a router's navigator, reaches the host one frame after its first build and
  after each change to its bar while it shows. At launch the host waits for
  that first page before drawing the bar's controls, so they appear without
  animating in.
- **Limits.** Tabs are identified by index, so adding or removing a page
  anywhere but the end hands each later tab's kept state to the page now at
  its index. Pages whose root is not a scaffold share the host's
  `refreshController`. Only one scaffold at a page's root is hosted; two side
  by side do not each add a bar.

With go_router, a `StatefulShellRoute` hands its branch navigators to
`navigatorContainerBuilder`; pass them as `tabs` and select from the shell:

```dart
StatefulShellRoute(
  builder: (context, state, shell) => shell,
  navigatorContainerBuilder: (context, shell, children) => PrismScaffold(
    tabBar: PrismTabBar(
      selectedIndex: shell.currentIndex,
      onSelected: (index) =>
          shell.goBranch(index, initialLocation: index == shell.currentIndex),
      tabs: destinations,
    ),
    tabs: children,
  ),
  branches: branches,
)
```

The first page of a branch navigator declares the tab's bar. The host hosts
each tab's first screen only, so open every other page on the root navigator,
above the whole tab layout. With go_router, give the sub-routes of a branch
`parentNavigatorKey: rootNavigatorKey`:

```dart
GoRoute(
  path: '/inbox',
  builder: (context, state) => const InboxPage(),
  routes: [
    GoRoute(
      path: 'message/:id',
      parentNavigatorKey: rootNavigatorKey,
      builder: (context, state) => MessagePage(id: state.pathParameters['id']!),
    ),
  ],
)
```

A debug build prints a warning the first time a page is pushed on a tab's own
navigator, because the tab's bar would stay drawn over it.

## Scrolling pages

Pass `slivers:` instead of `body:` and the scaffold builds the scroll view:

```dart
PrismScaffold(
  title: const Text('Applications'),
  largeTitle: const Text('Applications'),
  toolbar: [PrismToolbarGroup(items: [filter]), PrismToolbarGroup(items: [sort, search])],
  onRefresh: reload,
  bottomBar: PrismButton(label: 'Save', onPressed: save),
  slivers: [
    SliverList.builder(
      itemCount: 30,
      itemBuilder: (context, index) => ListTile(title: Text('Item $index')),
    ),
  ],
)
```

It pads the content below the bar, large title and accessory and above the tab
bar, `bottomBar` and keyboard; follows the scroll for the edge effects and the
large title; and dismisses the keyboard on drag. `scrollController` hands the
page its controller. Pinned `SliverPersistentHeader`s pin below the bar, and
`SliverFillRemaining` fills the space between the insets, for empty and error
states. Like `SliverSafeArea`, the page removes the insets it applies from the
`MediaQuery` its slivers see, so a nested scroll view, such as a horizontal
`ListView` in a card, does not pad itself by the bars or the rail again.
`bottomBar` pins a bar above the home indicator, tab bar or keyboard; on iOS it
rests 28 points above the window's bottom edge and 10 above the keyboard, as
native bottom toolbars and search fields do. Content under it takes a bottom
scroll edge effect in the same glass group as
the top one. That edge follows the bar's laid-out height, so a bar that
collapses to nothing (a presence animation kept mounted) fades its edge out
over its last `revealExtent` points (16 by default) and draws none at zero height. Like a Material `bottomNavigationBar`, it is offered the screen's
height and must size to its content: an `Align` or a presence animation that
fills its constraints would cover the page, so wrap one in
`Column(mainAxisSize: MainAxisSize.min)`. A `body` still works for content that builds its own scrollable:
the insets arrive as `MediaQuery.padding` ([Content under
glass](chrome_and_transitions.md#content-under-glass) covers explicit padding). When that body's lists sit one level
down, pass `scrollDepth: 1`; for a tab view whose pages stay alive, use
[`PrismScrollSource`](#which-scroll-view-drives-the-bar). A reversed body, such as a
chat's `ListView(reverse: true)`, is read as it appears on screen: the edge
effects, large title, hide on scroll, pull to refresh and the status-bar tap
follow the screen's top and bottom, not the list's start and end. To keep
several tabs alive in one scaffold, use [`tabs`](#hosting-tabs). A scaffold
can also host several tabs by swapping its `body` and `scrollController` per
tab, rebuilding each tab when it shows:
when the controller changes, the edge effects, large title and hide on scroll
take the new scroll view's position without waiting for a scroll, start from
the top when the new tab has no scroll view, and show the bar in full.

### Which scroll view drives the bar

The scroll edges, large title, hide on scroll, tab bar minimization and pull
to refresh all follow one scroll view. By default it is the one at
`scrollDepth`. When the body keeps several scroll views alive and only one
shows at a time, such as a `TabBarView` whose pages are kept alive, wrap each
page in a `PrismScrollSource` and mark the showing one `active`:

```dart
PrismScaffold(
  title: const Text('Library'),
  accessory: tabStrip,
  onRefresh: library.reload,
  body: TabBarView(
    controller: tabs,
    children: [
      for (final (index, page) in pages.indexed)
        PrismScrollSource(active: index == selected, child: page),
    ],
  ),
)
```

- Inside a source, `scrollDepth` counts from the source, so lists directly in
  the pages drive the bar with the default depth of 0; there is no need for
  `scrollDepth: 1`.
- An inactive source's scroll views never move the bar, hide it, collapse the
  title, minimize the tab bar or start a refresh, even while they lay out or
  scroll off screen. Their notifications still reach your own listeners.
- When a source becomes active, the bar takes the position of its scroll view
  without waiting for a scroll: the edge effects, large title and tab bar
  follow it, and a hidden bar returns.
- Sources nest. A source counts only while every source above it is active,
  and the innermost active source's scroll view drives the bar.
- A scaffold without sources follows `scrollDepth` as before.

### Pull to refresh

`onRefresh` is the whole API, for `slivers` and for a `body`:

```dart
PrismScaffold(
  title: const Text('Inbox'),
  onRefresh: () => inbox.reload(),
  slivers: [
    SliverList.builder(
      itemCount: 30,
      itemBuilder: (context, index) => ListTile(title: Text('Message $index')),
    ),
  ],
)
```

On a window with a side rail the scaffold insets every sliver so content clears
the rail. Wrap a horizontal list in `PrismSliverEdgeToEdge.box` to let it rest
inside that inset but scroll under the rail; it keeps the side insets in its
`MediaQuery.padding`, so a horizontal `ListView` without its own padding rests
inside them, and you can read `MediaQuery.paddingOf` for them when you add your
own page margin. Plain slivers see no padding.


With a compact title or accessory-only header, pulling scales and fades a circle
into the gap below the entire header (including search, filters and tabs). The
body holds that gap while refreshing and returns when the indicator disappears.
The presentation is selected at the start of the pull; a collapsed large title
does not change the page's presentation.

With a large title, scrolling custom header, or no top chrome, pulling the content
down draws a black drop out of the Dynamic Island, or out
of the notch on iPhones that have one. Where the window has neither (iPhone
Duo, a sheet, landscape, other platforms) it comes out of the top edge.
In dark appearance, a thin translucent white outline separates the emerging
drop and detached circle from dark content. It does not outline the sensor
housing itself.

1. The drop holds a ring that fills clockwise from the top as the pull grows.
2. Once the ring is whole the drop pinches off into a circle that swells and
   breathes while it is held: a release will now refresh. Pulling back merges
   it into its anchor again.
3. Released, the circle rests level with the bar's controls and spins until
   the future completes.
4. The ring closes into a white disc with a check, then the circle merges back.

The drop floats over the chrome and never moves the content, and it ignores a
pull while a refresh is already running.

**Start it from code.** Give the scaffold a `PrismRefreshController` to
refresh without a pull, such as when a tab is tapped again. The drop leaves its
anchor, pinches off and spins exactly as after a released pull:

```dart
final refresh = PrismRefreshController();

PrismScaffold(
  onRefresh: feed.reload,
  refreshController: refresh,
  slivers: const [SliverToBoxAdapter(child: Text('Feed'))],
)

await refresh.refresh();
final isRefreshing = refresh.isRefreshing;
```

`refresh()` joins a refresh already running. The controller notifies listeners
when `isRefreshing` changes; dispose it when its owner is disposed.

**Hosting tabs.** With [`tabs`](#hosting-tabs) each tab keeps its own
refresh: it runs on while the tab is hidden, shows its spinner again when the
tab returns, and plays its haptic only if the tab is showing when it ends.
A scaffold that swaps its `body` per tab instead should give each tab its
own `PrismRefreshController`. A change of `refreshController` is what tells the
scaffold the tab changed: a refresh still running is dropped, the drop returns
to rest at once, the page is no longer held below the header, and the earlier
future finishes without a haptic or any effect on the new tab. A change of
`scrollController` or `onRefresh` alone keeps a running refresh, because both
also change within one tab: an inline `onRefresh` closure is new on every
build, and a page may build a new scroll controller when the refresh itself
brings new content.

**Report a failure.** A callback whose future completes with `false`, such as
`() => feed.reload()` for a `Future<bool> reload()` or an `async` block that
returns `false`, or one that throws, ends without the check and without the
success haptic: the spinner just returns. Any other value, or none, is a
success.

**Turn it on and off freely.** `onRefresh: canRefresh ? reload : null` keeps
the page's scroll position, focus and bar when it changes; the scaffold builds
the same tree either way.

**Haptics** mark four moments on iOS and Android: the drop starting to leave
its anchor, the pinch-off, releasing an armed pull, and a successful completion.
They go through the theme's `PrismHaptics` hook when you set one, as
`PrismHapticComponent.refresh` events of kind `refreshPulled`, `refreshArmed`,
`refreshReleased`, `refreshSucceeded` and `refreshFailed` (silent by default),
so an app can route them through its own
haptics setting or drop them.

`refreshReleased` plays a light impact by default. It fires once when an armed
pull is released, not for a programmatic refresh or a pull released below the
arming threshold. Consumers with exhaustive switches over `PrismHapticKind`
must handle this event when updating.

```dart
PrismThemeData(
  haptics: PrismHaptics((context, event) => appHaptics.play(event)),
)
```

It follows the scroll view that drives the bar (`scrollDepth`). `slivers` can
always be pulled; a `body` scroll view shorter than the window needs
`AlwaysScrollableScrollPhysics`. The indicator owns its animation resources; an
app-created refresh controller remains app-owned. The indicator is always black,
and its position follows the device and header layout.
`PrismSystemChrome.dynamicIsland` reports the island's frame, or null,
for your own island-anchored effects.

`header:` puts your own heading at the top of the slivers, such as a detail
page's icon and title; it scrolls away under the bar and the inline `title`
fades in once it has, as after a large title. The large title fades over 200 ms
with ease-in-out timing. As on iOS, a scroll that the user lets go of with the
large title row half scrolled settles the row: once the scroll comes to rest
past the row's middle the page animates on until the title collapses, and short
of it back until the title is fully expanded. The snap waits for a fling to stop
and for a finger to lift, applies only to the scroll view the title follows
(the slivers or the body list at `scrollDepth`, reversed lists included), and
is skipped when the content is too short to collapse the title, after a
programmatic scroll, and under Reduce Motion. A custom `header` does not snap. The inline title fades and rises 15 points with separate
native-fitted reveal/hide springs (`revealSpring` and `hideSpring`).

Automatic inline titles center when they fit between the controls, then align
to the leading edge when crowded to use the available space before truncating.
They lead by default when the bar has more than one action (toolbar items and a
`trailing` widget, in the bar or on the rail), and on the folded iPhone Duo
outside sheets; sheets there, the unfolded Duo and other iPhones center.
`PrismTitle` glass capsules retain their centered default. Set `titleAlignment`
to `leading`, `center` or `trailing`; directional alignment mirrors in RTL.
`largeTitleAlignment` independently controls the expanded title, leading by default.
Title widgets keep their own pointer and keyboard input. Only the active title
participates in focus and accessibility.

Use `PrismNavigationBarStyle.titleDisplayMode` with either scaffold or sliver
bars. The four values correspond to SwiftUI's toolbar title modes.

| Mode | iPhone Duo with a vertical bar | Horizontal bar |
| --- | --- | --- |
| `automatic` | Large type in the control row | Uses the supplied title widgets. The Duo's horizontal layout also expands a single `Text` title; any other title widget stays in the control row. |
| `inline` | Compact type in the control row | Compact type in the control row |
| `inlineLarge` | Large type in the control row | Large type in the control row |
| `large` | Large type in the control row | Large type in a separate row beneath the controls |

On the Duo rail, large titles use 28-point bold type, or 22 points with an
11-point subtitle. Compact titles use 17-point semibold type, or 15 points with
a 12-point subtitle; a `PrismTitle` keeps 17 points beside its subtitle. The
measured bar is 58 points: the title centres in its
48-point control row, and the 10 points beneath end the bar frame, where the
hard scroll edge and its hairline stop and the content starts. Text styles, row
height, padding, spacing and alignment still accept overrides. An explicit
`largeTitleExtent` with a supplied `largeTitle` keeps a separate expanded row in
automatic mode. Use `PrismSystemChrome.setVerticalBarBehavior` to select
the system's automatic or disabled vertical-bar behavior.

Automatic minimization hides a titled rail bar as content advances and brings
the same title back on reversal, including in sheets. Horizontal bars and
scaffolds with a custom `header` stay pinned automatically. A custom header's
compact title appears when the header crosses the bar. `never` pins the bar and lets an in-row large title
switch to compact type as content advances. Use `onScrollDown` to specify the
hide direction yourself. Pair it with `atScrollEdge` to return with the content
top. Automatic rail minimization follows the system's reversal behavior.
`onScrollUp` hides the bar when scrolling back toward the top and restores it
at the top or when content advances again.

Rail safe-area adjustment follows the bar by default. The folded Duo fixture
goes from 82 points of pinned clearance to 24 when minimized. The leading
scroll extent stays fixed, so the rows travel with the gesture while the
pinned clearance adjusts. A caller-owned `body` receives stable top padding
for the same reason. Horizontal bars keep fixed clearance by default. Use
`enabled` or `disabled` to choose the pinned clearance behavior explicitly.

Other changes to the bar's height do move the leading scroll extent: a title
or subtitle the page shows or hides (on the rail, a title is all that keeps an
otherwise empty top row), an accessory, or a tab bar docked at the top. While
the scroll view that drives the bar is scrolled past its top, the scaffold
shifts its offset by the same amount in the same frame, so the content stays
where it is on screen and under the finger, as content insets do in UIKit. At
the top the content moves with the bar and stays below it. A search bar that
moves up into the bar still carries the content with it.

A bar that hides on scroll down moves off-screen at full presence. The
scaffold's top edge shrinks to the status-bar edge where present and grows back
with the bar on reveal. On the outer Duo display the bar-owned edge disappears
with the bar. Rail controls in a scaffold remain fixed and accessories stay
interactive at the top. The Duo keeps 16 points between a top accessory and the
body by default, which `contentSpacing` can override. A top-docked tab bar follows the
navigation bar. Other docks remain independent. Minimization is scroll-driven
and also works with `scrollEdge: false`. Use `header` for custom page content
that scrolls away below the navigation bar. See [the measurements](https://github.com/rehmatsg/liquid_prism/blob/main/research/specs/navigation_bar_spec.json).

`trailing:` places a widget of your own before the action capsules, such as a
credits pill or a counter, centred on the control row 8 points from the first
capsule (or at the trailing edge without actions). An interactive heading, such
as a feed switcher with a menu, can use `title` or `leading`. The leading slot
takes any widget, bounded by the
actions and `trailing`, 12 points before them, so a long label ellipsizes
rather than running under them. An inline title taller than the bar's row,
such as a logo beside two lines at a large text size, scales down to fit the
row instead of overflowing it.

A text button in glass, such as Invite, also goes in `trailing:`; it stays in
the top bar on iPhone Duo, where only the icon actions move to the rail, and
there ends at the content's edge, the rail's 12 points from its column.

Toolbar items split the same way on a vertical rail, as SwiftUI's do: an item
with an icon moves into the rail, and a text-only item or custom widget stays
in a horizontal bar. A text `topLeading` item, such as Select All, keeps the
top bar's leading edge and a text `topTrailing` item, such as Done, its
trailing edge, each in the bar's own glass capsule. Bottom items that move
sit at the rail's bottom, a gap above any tab bar there, keeping their groups,
while the rest keep the bottom bar, as Photos keeps a "Show Selected" label
below its grid while Share and Delete move into the rail. A group moves only
when all of its items can, so related items share an axis. Override the
inference with `PrismToolbarItem(axisBehavior:)`, as SwiftUI's
`axisBehavior(_:)`: `horizontalOnly` for an item whose label alternates
between a symbol and text, `verticalPreferred` for a custom widget with a good
vertical form. Flexible spacers collapse on the rail; fixed spacers keep their
extent.

`hiddenScrollEdges` drops the scroll edge effect on the edges it names, as
SwiftUI's `scrollEdgeEffectHidden(_:for:)`: `{PrismEdge.bottom}` for a
floating selection bar whose glass needs no fade beneath it, in an app whose
theme asks for the soft bottom edge. `scrollEdge: false` still turns both edges
off.

### Glass titles and avatars

Changing `avatar` or `leading` animates between the above-avatar, inline-avatar,
and title-only layouts with the shared spring. When moving between the above
and inline positions, one avatar stays mounted and animates its position and
size with one visible overshoot (300 ms spring response, 0.22 bounce).
The capsule and scaffold use the same timing. The avatar child is laid out
at its declared destination slot size, so its own corner geometry remains
proportional; its painted size follows the transition while its state stays
mounted. It fades only when entering or leaving the title-only layout. The scaffold animates its title
height with the composition, including accessory and body placement. Keep the
same title widget identity to preserve the transition; rapid changes retarget the
spring, and Reduce Motion snaps to the new layout. The showcase's Conversation
page (Components › Navigation Titles) cycles through all three by tapping its
title.

`PrismTitle` puts the title in a glass capsule, as SwiftUI chat and
contact screens do. `child` is the title (usually `Text`, or any widget),
`leading` sits inside the capsule before it (a small avatar), and `avatar` sits
above it, with the capsule tucked 6 points under (a conversation header). Each
is optional except the title; `onPressed` makes the whole capsule one button.

```dart
PrismScaffold(
  title: PrismTitle(
    avatar: ClipOval(child: Image.asset('friday.png')),
    onPressed: openContact,
    child: const Text('Friday'),
  ),
  toolbar: [PrismToolbarItem(icon: const Icon(CupertinoIcons.phone), label: 'Call', onPressed: call)],
  body: conversation,
)

PrismScaffold(
  title: PrismTitle(
    leading: ClipOval(child: Image.asset('spacy.png')),
    child: const Text('Spacy'),
  ),
  trailing: PrismButton(label: 'Invite', onPressed: invite),
  body: conversation,
)
```

The avatar and leading are laid out in squares (64 and 22 points by default)
so the bar knows its height: with an avatar it grows below the control row,
which the leading control, actions and `trailing` keep, and the content starts
below the capsule. For an inline company avatar, use `leading` with
`PrismTitleStyle(leadingSize: 32)`. Because an `avatar` docks into the same
inline `leading` slot when switched from `avatar:` to `leading:`, `leadingSize`
also sets the docked avatar size; set it on individual `PrismTitle`s rather than
in `PrismNavigationBarStyle.titleCapsule` when leading logos and docked avatars
should differ. The leading is centred in the capsule's
height and treated as a circle, as far from the capsule's start as from its top
and bottom at every height. A rounded-square logo passes its
`leadingCornerRadius`, which moves it in until its corners clear the capsule's
rounded end by as much; `leadingPadding` sets exact insets instead and overrides
the radius. A scaffold or sliver bar's `subtitle` belongs
inside the glass capsule beneath the title text, as natively: the
title keeps its size and place, and the glass grows downward to hold the second
line, keeping the corner radius of the one-line capsule instead of becoming a
taller capsule. Adding or removing the subtitle springs the glass and the bar
together on the title's composition spring, so an avatar above stays still.
Inline capsules match the
bar's icon-button height by default (44 points on top bars, 48 on rails), using
adaptive vertical insets around logos and subtitle lines. Custom toolbar heights
are respected. Explicit title padding/minimum heights and larger accessibility
text can require a taller capsule. Sizes, padding and
glass come from `PrismTitleStyle`, on the title or app-wide in
`PrismNavigationBarStyle.titleCapsule`.

A static glass title uses toolbar optics, retaining refraction at compact heights.
A glass title reveals through its optical material presence, with its logo and
text following the same progress. It never passes through a whole-title opacity
or image-filter layer, so the backdrop stays live throughout the reveal.
Text and glass titles, and any page with an `accessory` (including one with no
top bar, such as a search header), take the full top scroll edge, down to the
bottom of the bar, so a glass title's capsule sits inside it. The fade past the
bar keeps bare text legible, so it runs below a text title, a large title or an
accessory; a glass title with nothing bare on the edge has its fade end at the
bottom of the glass instead (`topEdgeInset`). Actions-only bars
and bars minimized on scroll down without a reveal take a compact edge
over the status bar instead: it ends as far below the Dynamic Island as the
island sits below the screen's top edge (the status bar's bottom without an
island), so no page with top chrome is left without a top edge. Sheets have no
status bar beneath them and keep only the full edge. The bottom scroll edge is independent. On vertical-rail
layouts, ordinary automatic titles lead when the page has trailing actions and
center when it has none; glass titles remain centered and explicit alignment
wins.

Toolbar groups retain their full glass contour while their reserved layout
extent changes. The parent toolbar owns this transition for its groups;
standalone groups own their own. Activity badges without a count use the full native
badge height, placed consistently in horizontal and vertical bars. Counted toolbar badges grow inward from their trailing edge; tab/sidebar badge centers stay fixed as text grows.

A `slivers` page scrolls back to the top when its tab is tapped again and, on
iOS, when the status bar is tapped. `PrismTabReselection.maybeOf(context)`
reports reselections for anything else, such as focusing a search field. The
scaffold supplies the background, keyboard avoidance and these behaviours, so a
page needs no Material `Scaffold`; keep one (or a `Material` ancestor) only for
Material widgets that need it, such as ink effects or snack bars.

## Sliver app bar

`PrismSliverAppBar` is the scaffold's top bar as a pinned sliver, for
pages built on a `CustomScrollView`. Make it the first sliver:

```dart
CustomScrollView(
  slivers: [
    PrismSliverAppBar(
      title: const Text('Library'),
      largeTitle: const Text('Library'),
      toolbar: [PrismToolbarGroup(items: [activity]), PrismToolbarGroup(items: [share, more])],
      accessory: PreferredSize(preferredSize: const Size.fromHeight(48), child: tabs),
    ),
    SliverList.builder(
      itemCount: 30,
      itemBuilder: (context, index) => ListTile(title: Text('Item $index')),
    ),
  ],
)
```

It takes `leading` (or implies a back or close button), `title`,
`largeTitle`, `subtitle`, `toolbar`, `trailing`, `accessory`, `sheet`, `backgroundColor`,
`scrollEdge`, `scrollEdgeStyle` and `navigationBarStyle`, with the scaffold's
measured geometry: 16-point edges, the 44-point control row under the status
bar, a 52-point large title row that rides the scroll before the titles swap
on a timer, and 16 points of clearance before the content. It places its controls and
titles with the scaffold's own row layout, so they stay inside the horizontal
safe area and the navigation bar's `contentPadding`, beside a corner status bar
and clear of a system rail, exactly as in a `PrismScaffold`. A sliver cannot
reach into the rail, so on a rail layout its toolbar stays in the bar. The bar's glass and
its edge effect share one glass group; the controls refract the blurred, faded
content painted by that effect.

### Page background and status bar

Like a native page, a `PrismScaffold` is opaque: it paints
`PrismColors.systemBackground` (white, or black in dark appearance) behind the
body, so the previous route does not show through during a push, and its scroll
edges fade toward the same color. On an elevated surface, such as a
`CupertinoSheetRoute`, which paints no surface of its own, dark appearance uses
the elevated `#1C1C1E` instead. `backgroundColor`, then
`PrismScaffoldStyle.backgroundColor` (through `style` or the theme's
`scaffold`), replace it; pass `PrismColors.systemGroupedBackground` behind
form sections. A fully transparent color, such as `Color(0x00000000)`, paints
nothing and leaves the scroll edges blurring only; use it for a page over a
wallpaper or an embedded preview.

The outermost scaffold also sets the status bar style: dark content on a light
page and light content on a dark page, following `PrismTheme.brightnessOf`.
Nested scaffolds leave it alone. Set `PrismScaffoldStyle.systemOverlayStyle` to
choose a style, or `setsSystemOverlayStyle: false` to leave the status bar to
the app, for example when it calls `SystemChrome.setSystemUIOverlayStyle`.
