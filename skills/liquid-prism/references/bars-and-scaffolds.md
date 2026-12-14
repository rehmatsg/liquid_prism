# Bars and scaffolds

`PrismScaffold` is a page: it floats a navigation bar, toolbars, a tab bar and
a bottom bar over full-window content, pads the content for them, draws scroll
edge effects, handles the keyboard, and moves its chrome into a side rail or
sidebar where the window calls for it. It needs no Material `Scaffold`.

Contents: choosing a composition, insets, titles, toolbar content, back
button, tab bar and sidebar, bottom bar, pull to refresh, scroll edges,
background and status bar, `PrismSliverAppBar`.

## Choose the composition

| Need | Use |
| --- | --- |
| An ordinary scrolling page | `PrismScaffold(slivers: [...])`; the scaffold owns the scroll view and insets |
| Your own scroll view (reversed chat list, `PageView`, `TabBarView`, map) | `PrismScaffold(body: ...)`; the body applies `MediaQuery.padding` itself |
| A `CustomScrollView` you own, with a glass bar | `PrismSliverAppBar` as its first sliver |
| A fixed row under the title (filters, segmented tabs, search) | `accessory: PreferredSize(...)` |
| Content that scrolls away before the compact title shows | `header:` (slivers only; not with `largeTitle`) |
| Floating glass controls without a page | `PrismToolbar`, `PrismToolbar.group`, `PrismTabBar` |
| An app's top-level tabs, each kept alive with its own bar | One host `PrismScaffold(tabBar: ..., tabs: [...])`; each page's root `PrismScaffold` declares that tab's bar |

Pass exactly one of `body`, `slivers` and `tabs`.

```dart
PrismScaffold(
  title: const Text('Inbox'),
  largeTitle: const Text('Inbox'),
  toolbar: [
    PrismToolbarItem(
      icon: const Icon(CupertinoIcons.square_pencil),
      label: 'Compose',
      onPressed: compose,
    ),
  ],
  onRefresh: reload,
  slivers: [
    SliverList.builder(
      itemCount: messages.length,
      itemBuilder: (context, index) => Text(messages[index]),
    ),
  ],
)
```

## Insets: who pads what

- `slivers`: the scaffold pads all four sides (bars, tab bar, rail, keyboard)
  and removes those insets from the slivers' `MediaQuery`, so nested scroll
  views do not pad again. A `SliverPadding` adds to the insets. Pinned
  `SliverPersistentHeader`s pin below the bar; `SliverFillRemaining` fills the
  space between bars for empty and error states.
- A horizontal list that should scroll under the side rail goes in
  `PrismSliverEdgeToEdge.box(child: ...)`.
- `body`: the covered space arrives as `MediaQuery.padding`. A vertical
  `ListView` or `GridView` with no `padding` applies it automatically. With an
  explicit `padding`, add the published insets yourself, read from a context
  inside the body (the page's own `context` sits above the scaffold):

```dart
PrismScaffold(
  title: const Text('Maya'),
  bottomBar: composer,
  body: Builder(
    builder: (context) => ListView(
      reverse: true,
      padding:
          const EdgeInsets.symmetric(horizontal: 16) +
          MediaQuery.paddingOf(context),
      children: bubbles,
    ),
  ),
)
```

- Apply the insets exactly once. With `slivers`, add no `SliverSafeArea`,
  bar-height `SizedBox` or extra top padding. With `body`, use one of: a list
  without `padding`, explicit padding plus `MediaQuery.paddingOf`, or a
  `SafeArea`. Prefer scroll padding over `SafeArea`: content should scroll
  under the glass, not stop at it.
- When the body's scroll view is nested, pass `scrollDepth: 1` so titles,
  edges and refresh follow the right scrollable. Count the actual nesting
  rather than raising it until things animate.
- When several scroll views stay alive and one shows at a time, as in a
  `TabBarView` with kept-alive pages, wrap each page in
  `PrismScrollSource(active: index == selected, child: page)` and keep
  `scrollDepth` at 0: depth counts from the source, hidden pages never move
  the bar, and the bar takes the shown page's position when it switches. Do
  not filter scroll notifications or re-dispatch metrics by hand.
- `PrismScaffold.contentInsetsOf(context)` returns safe-area and rail insets
  (not bar heights) for overlays outside the body, such as a sheet's handle.
  `PrismScaffold.placementOf(context)` returns `bottom`, `leftRail` or
  `rightRail`.
- The keyboard is folded into the body's bottom padding.
  `resizeToAvoidBottomInset: false` hands keyboard avoidance to the body; do
  not handle it in both places.

## Titles

- `title` is the compact title, `largeTitle` the expanded one (they are usually
  the same `Text`), `subtitle` a second line.
- A large title left half scrolled snaps open or closed when the scroll comes
  to rest, as on iOS. Nothing to configure; do not add snapping physics.
- `PrismTitle` puts the title in a glass capsule, with `leading` (small avatar
  inside) or `avatar` (above), and `onPressed` making it one button. Keep the
  same title widget when changing its avatar so the layouts animate.
- `titleMenu` with `onTitleMenuSelected` makes the inline title open a native
  menu with the iOS chevron. Do not build a tappable title with a drawn chevron.
- `historyTitle` names the page in the back button's long-press history.
- `navigationBarStyle: PrismNavigationBarStyle(...)` (or theme
  `navigationBar`) sets `titleDisplayMode`, `titleAlignment`,
  `minimizationBehavior` (`onScrollDown` hides the bar as content advances),
  `minimizationRestoration` and spacing. Defaults follow iOS per device.

```dart
PrismScaffold(
  title: PrismTitle(
    avatar: const CircleAvatar(child: Text('LB')),
    onPressed: openContact,
    child: const Text('Leo Brandt'),
  ),
  toolbar: [
    PrismToolbarItem(
      icon: const Icon(CupertinoIcons.phone),
      label: 'Call',
      onPressed: call,
    ),
  ],
  body: conversation,
)
```

## Toolbar content

`toolbar:` takes a `List<PrismToolbarContent>`. Items default to the top
trailing region; `placement:` moves them to `topLeading`, `principal`
(replaces the inline title), `bottomLeading`, `bottom` or `bottomTrailing`.

- Consecutive `PrismToolbarItem`s share one glass capsule.
  `PrismToolbarGroup(items: [...])` starts a separate capsule.
- `role: PrismButtonRole.confirm` makes a primary action (Done, Add) that
  stands alone in a tinted capsule; `prominent: true` gives that look to any
  role, such as a prominent destructive action.
- `sharedBackground: false` keeps an item, such as an account avatar, in the
  bar without glass.
- `PrismToolbarItem.menu(...)` opens a native menu. `PrismToolbarItem.custom(
  child: ...)` hosts your own widget, which keeps its own input and gets glass
  only inside a `PrismToolbarGroup`.
- `PrismToolbarSpacer.fixed(n)` and `PrismToolbarSpacer.flexible()` separate
  capsules.
- `badge:`, `selected:` and `foregroundColor:` are per item. Give items stable
  keys or distinct labels: changes animate by identity.
- `overflow:` decides what folds into the "More" menu when the iPhone Duo rail
  runs out of room: `PrismToolbarOverflow.priority(n)` (lower folds first),
  `never`, or `always` (menu only, in every layout). `overflowMenu:` on the
  scaffold adds menu-only elements after the folded items.
- Text-only items stay in a horizontal bar on the Duo while icon items move to
  the rail. `axisBehavior:` overrides that.
- `trailing:` is a widget before the action capsules, for a text button in
  glass (Invite) or a counter.

```dart
PrismScaffold(
  title: const Text('Edit'),
  toolbar: [
    PrismToolbarItem(
      label: 'Share',
      icon: const Icon(CupertinoIcons.share),
      onPressed: share,
      overflow: const PrismToolbarOverflow.priority(1),
    ),
    PrismToolbarItem(
      label: 'Done',
      icon: const Icon(CupertinoIcons.checkmark),
      role: PrismButtonRole.confirm,
      onPressed: done,
    ),
    PrismToolbarItem(
      label: 'Archive',
      onPressed: archive,
      overflow: PrismToolbarOverflow.always,
    ),
  ],
  overflowMenu: [
    PrismMenuAction<void>(title: 'Export', onSelected: exportDraft),
  ],
  slivers: const [SliverToBoxAdapter(child: Text('Draft'))],
)
```

Outside a scaffold, `PrismToolbar.group(items: [...])` is one capsule and
`PrismToolbar(content: [...])` lays out several.

## Back button

With no `leading`, a route that can pop gets a `PrismBackButton` (a close mark
on a fullscreen dialog). `automaticallyImplyLeading: false` removes it.

- Holding it lists earlier pages of the navigator, as UIKit does. Pages are
  named by `historyTitle` or the route's title (`CupertinoPageRoute(title:)`);
  untitled pages are left out.
- `PrismBackButton(menu: ...)` replaces the list;
  `PrismToolbarStyle(showsBackHistory: false)` turns it off.
- `PrismToolbarStyle(backIcon:, closeIcon:)` in the theme swaps the glyphs
  everywhere, including the implied button.
- On a push or pop between full pages the Back button stays at the leading
  edge: it takes over a leading toolbar item's capsule, or materializes in
  place when the page below has no leading item. A custom `leading` widget
  other than `PrismBackButton` slides with its page.
- Bar capsules that change content across a push bulge and swap glyphs at
  0.2 scale on measured springs; under Reduce Motion they cross-fade in place.
- During a back swipe the outgoing bar items hold still; capsules shared with
  the page below follow about half the swipe, and the morph runs on release.

## Tab bar, sidebar and docks

Pass a `PrismTabBar` to `tabBar:`. The scaffold floats it 21 points above the
bottom edge on iPhone, stacks it in the rail on the iPhone Duo, and hides a
bottom tab bar while the keyboard is up.

- `tabBarPlacement: PrismTabBarPlacement.sidebar` lists the tabs in a glass
  sidebar at regular width (unfolded iPhone Duo), with a toggle to hide it.
- `top`, `bottom`, `leading` and `trailing` dock the tabs explicitly;
  `automatic` follows the system.
- `PrismScaffoldStyle` sets `tabBarMargin`, `tabBarAlignment`,
  `tabBarMaxWidth` and the same for `bottomBar`.
- For top-level tabs, use one host scaffold with `tabs:` (the pages, by tab
  index) and keep the selection in `PrismTabBar.selectedIndex`. Give each
  page a `PrismScaffold` at its root with that tab's title, toolbar,
  refresh and scroll controller; inside the host it draws no second frame.
  Pages build on first selection and stay alive, each tab keeps its scroll
  state and refresh, and the bar morphs between tabs. With go_router, build
  the host in `StatefulShellRoute.navigatorContainerBuilder` and pass its
  `children` as `tabs`, and open every page past a tab's first screen on
  the root navigator (`parentNavigatorKey: rootNavigatorKey`). Do not keep tabs alive in an `IndexedStack` in the
  scaffold's `body`, filter hidden tabs' scroll notifications, or report a
  tab's bar to the shell by hand.
- `PrismTab(role: PrismTabRole.prominent)` draws one tab as a separate glass
  circle after the bar (below the rail on the iPhone Duo), icon only. It keeps
  its index and selects through `onSelected` like any tab; an action such as
  Compose can open a page and keep the current tab selected. At most one tab
  per role; `PrismTabRole.search` is laid out as an ordinary tab.
- `tabBarMinimizeBehavior: PrismTabBarMinimizeBehavior.onScrollDown`
  collapses the bottom tab bar to its selected tab after 65 points of scroll
  in one drag, as on the iPhone; tapping that tab, the status bar or
  scrolling back to the top restores it. A prominent tab stays as the
  trailing circle, and a search tab takes that circle when there is none.
  The default is `never`; the rail and sidebar never minimize. Outside a
  scaffold, drive `PrismTabBar(minimized:, onExpand:)` yourself. Do not hide
  or shrink the tab bar on scroll by hand.
- For a search destination, add a `PrismTabRole.search` tab and pass
  `tabBarSearch: PrismTabBarSearch(controller:, placeholder:, onChanged:,
  onSubmitted:)` to the scaffold. The search tab becomes the trailing circle;
  selecting it (through your `onSelected`) opens a focused field that rises
  above the keyboard, on the bottom bar and on the iPhone Duo rail, and its
  close button or the collapsed tab re-selects the previous tab through
  `onSelected`. Show results in the search tab's page; the app keeps the
  query text. A prominent tab takes the circle instead, and the sidebar and
  side docks show no bottom field. Do not build a bottom search bar by hand.
- For a mini player or other persistent control tied to the tabs, pass
  `tabBarAccessory:` to the scaffold. It draws a 48 point glass capsule above
  the bottom bar (in the content column beside the iPhone Duo rail), moves it
  into the bar's row while the bar is minimized, and adjusts the body's
  bottom inset. Inside, read `PrismTabBarAccessoryPlacement.of(context)`
  (`expanded` or `inline`) to switch to a compact layout. Do not stack your
  own glass bar above the tab bar.
- A `slivers` page scrolls to the top when its tab is tapped again and when
  the iOS status bar is tapped. `PrismTabReselection.maybeOf(context)` (from
  `primitives.dart`) reports reselection for other uses.

Do not branch on device names, screen width or orientation to place chrome.
The scaffold follows what UIKit reports; `placement:` forces one only for
special cases.

## Bottom bar

`bottomBar:` pins a widget (a composer, a selection bar) above the home
indicator, tab bar or keyboard, and adds its height to the content's bottom
padding. It is offered the full height and must size to its content: wrap an
`Align` or animation that expands in `Column(mainAxisSize: MainAxisSize.min)`.

Bottom toolbar items (placements `bottomLeading`, `bottom`, `bottomTrailing`)
and a `bottomBar` that is a `PrismToolbar` stay in place across a push or pop
and cross-fade their glyphs; any other `bottomBar` slides with its page.

## Pull to refresh

`onRefresh:` is the whole API, for `slivers` and `body`.

- Return the real reload's future. The indicator spins until it completes; do
  not add a spinner, delay or loading flag for the same reload.
- Never add `RefreshIndicator`, `CupertinoSliverRefreshControl` or a refresh
  package inside a scaffold with `onRefresh`.
- A `body` list shorter than the screen needs
  `physics: const AlwaysScrollableScrollPhysics()` to be pulled.
- A callback returning `Future<bool>` reports failure by completing with
  `false` (or throwing): the indicator ends without the check mark.
- `onRefresh: canRefresh ? reload : null` toggles it without losing state.
- To refresh from code, pass a `PrismRefreshController` as
  `refreshController` and call `refresh()`; dispose it with its owner.

## Scroll edges

The scaffold blurs and fades content under its top and bottom bars once it
scrolls there. It is on by default; do not add a blur or gradient of your own.

- `scrollEdge: false` turns both edges off; `hiddenScrollEdges:
  {PrismEdge.bottom}` drops one.
- `scrollEdgeStyle: const PrismScrollEdgeStyle(variant:
  PrismScrollEdgeVariant.hard)` gives the hard edge with a hairline, for a bar
  with a background.
- For a scroll view of your own (a horizontal carousel, a panel), wrap it in
  `PrismScrollEdge.fade(child: ...)`; its `style:` takes the strip depth
  (`extent`, `endExtent`), `sigma`, `fadeOpacity` and `plateau`.
- For your own bar, paint `PrismScrollEdge(progress:
  PrismScrollEdge.progressFor(offset))` as the bar background, below its
  controls, and put the bar in a `PrismGroup`.

## Background, status bar and sheets

- The scaffold is opaque: it paints `PrismColors.systemBackground`, and scroll
  edges fade toward it. Pass `backgroundColor:
  PrismColors.of(context).systemGroupedBackground` behind forms, or a fully
  transparent colour (`Color(0x00000000)`) only for a page over a wallpaper.
- The outermost scaffold sets the status bar style from the brightness. If the
  app sets it itself, use `PrismScaffoldStyle(setsSystemOverlayStyle: false)`.
- `sheet: true` gives a page inside a presented route sheet bar spacing. It is
  not a sheet: present sheets with the app's own route.
- A scaffold nested in another's body shares its window (rail, safe area). For
  a page drawn as its own window, such as a scaled device preview, give it its
  own `MediaQuery` and wrap it in `PrismSystemChromeScope`.

## PrismSliverAppBar

The scaffold's top bar as a pinned sliver, for a `CustomScrollView` you own.
Make it the first sliver and do not also give a scaffold a title for the same
region. It takes `title`, `largeTitle`, `subtitle`, `toolbar`, `trailing`,
`accessory`, `titleMenu`, `historyTitle`, `scrollEdgeStyle` and
`navigationBarStyle`, and lays them out with the scaffold's code.

```dart
CustomScrollView(
  slivers: [
    PrismSliverAppBar(
      title: const Text('Library'),
      largeTitle: const Text('Library'),
      toolbar: [
        PrismToolbarItem(
          icon: const Icon(CupertinoIcons.share),
          label: 'Share',
          onPressed: share,
        ),
      ],
    ),
    SliverList.builder(
      itemCount: books.length,
      itemBuilder: (context, index) => Text(books[index]),
    ),
  ],
)
```
