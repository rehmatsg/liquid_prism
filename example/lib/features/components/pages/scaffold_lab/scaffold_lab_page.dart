import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/pages/scaffold_lab/scaffold_lab_options.dart';
import 'package:liquid_prism_example/features/components/pages/sheet_route.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';

enum _Heading { automatic, large, inlineLarge, inline, header }

enum _Edge { soft, hard, off }

enum _Scrolling { automatic, sticky, away, reveal }

/// An interactive lab for scaffold layout and navigation styles.
class ScaffoldLabPage extends StatefulWidget {
  /// Creates a [ScaffoldLabPage].
  const new({
    super.key,
    this.sheet = false,
    this.scrollController,
    this.initialOptions,
  });

  /// The initial scaffold configuration shown by the lab.
  final ScaffoldLabOptions? initialOptions;

  /// Whether the lab is presented inside a sheet.
  final bool sheet;

  /// The optional controller for the lab scroll view.
  final ScrollController? scrollController;

  @override
  State<ScaffoldLabPage> createState() => _ScaffoldLabPageState();
}

class _ScaffoldLabPageState extends State<ScaffoldLabPage> {
  late ScaffoldLabOptions _options =
      widget.initialOptions ?? ScaffoldLabOptions();
  var _tab = 0;
  _Heading _heading = _Heading.automatic;
  _Edge _edge = _Edge.soft;
  _Scrolling _scrolling = _Scrolling.automatic;
  var _accessory = false;
  var _bottomBar = true;
  var _twoCapsules = true;
  var _badges = true;
  var _refresh = true;
  var _subtitle = false;
  var _search = false;
  var _miniPlayer = false;
  var _minimizeTabs = false;
  var _segment = 0;
  var _refreshed = 0;

  Widget _toggle(String title, bool value, ValueChanged<bool> onChanged) =>
      PrismFormRow(
        label: Text(title),
        trailing: PrismSwitch(
          key: ValueKey('lab-$title'),
          label: title,
          value: value,
          onChanged: (v) => setState(() => onChanged(v)),
        ),
      );

  Widget _choice<T extends Object>(
    String title,
    T value,
    Map<T, String> options,
    ValueChanged<T> onChanged,
  ) => ChoiceRow<T>(
    label: title,
    value: value,
    options: options,
    onChanged: (v) => setState(() => onChanged(v)),
  );

  Widget _bodyScroll(List<Widget> content) => Builder(
    builder: (context) => CustomScrollView(
      controller: widget.scrollController,
      slivers: [
        SliverPadding(
          padding: MediaQuery.paddingOf(context),
          sliver: SliverMainAxisGroup(slivers: content),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final share = PrismToolbarItem(
      icon: const Icon(CupertinoIcons.square_arrow_up),
      label: 'Share',
      placement: _options.actionPlacement,
      onPressed: () {},
    );
    final more = PrismToolbarItem(
      icon: const Icon(CupertinoIcons.ellipsis),
      label: 'More',
      placement: _options.actionPlacement,
      onPressed: () {},
    );
    final inbox = PrismToolbarItem(
      icon: const Icon(CupertinoIcons.tray),
      label: 'Inbox',
      placement: _options.actionPlacement,
      badge: _badges ? const PrismBadge.count(3) : null,
      onPressed: () {},
    );
    final content = [
      SliverPadding(
        padding: const EdgeInsets.only(top: 4, bottom: 8),
        sliver: SliverList.list(
          children: [
            PrismFormSection(
              header: const Text('Heading'),
              footer: const Text(
                'Automatic follows the bar placement. Sticky keeps the bar '
                'visible. Scroll away restores it at the top. Reveal '
                'restores it on reversal.',
              ),
              children: [
                _choice<_Heading>('Style', _heading, {
                  _Heading.automatic: 'Automatic',
                  _Heading.large: 'Large',
                  _Heading.inlineLarge: 'Inline large',
                  if (!_options.bodyMode &&
                      !_options.sliverAppBar &&
                      _options.scrollDepth == 0)
                    _Heading.header: 'Header',
                  _Heading.inline: 'Inline',
                }, (v) => _heading = v),
                _choice<_Scrolling>('Scroll behavior', _scrolling, const {
                  _Scrolling.automatic: 'Automatic',
                  _Scrolling.sticky: 'Sticky',
                  _Scrolling.away: 'Scroll away',
                  _Scrolling.reveal: 'Reveal',
                }, (v) => _scrolling = v),
              ],
            ),
            PrismFormSection(
              header: const Text('Edge effect'),
              footer: const Text(
                'Content under the bar blurs and fades. The glass refracts '
                'it as it is, before the effect.',
              ),
              children: [
                _choice<_Edge>('Variant', _edge, const {
                  _Edge.soft: 'Soft',
                  _Edge.hard: 'Hard',
                  _Edge.off: 'Off',
                }, (v) => _edge = v),
              ],
            ),
            PrismFormSection(
              header: const Text('Chrome'),
              children: [
                _toggle('Accessory row', _accessory, (v) => _accessory = v),
                _toggle('Bottom bar', _bottomBar, (v) => _bottomBar = v),
                _toggle('Two capsules', _twoCapsules, (v) => _twoCapsules = v),
                _toggle('Badges', _badges, (v) => _badges = v),
                _toggle('Pull to refresh', _refresh, (v) => _refresh = v),
                _toggle('Subtitle', _subtitle, (v) => _subtitle = v),
                if (_options.tabs) ...[
                  _toggle('Search activation', _search, (v) {
                    _search = v;
                    if (_tab > 2) _tab = 0;
                  }),
                  _toggle('Mini player', _miniPlayer, (v) => _miniPlayer = v),
                  _toggle(
                    'Minimize tab bar',
                    _minimizeTabs,
                    (v) => _minimizeTabs = v,
                  ),
                ],
              ],
            ),
            _options.controls(
              () => setState(() {
                if ((_options.bodyMode ||
                        _options.sliverAppBar ||
                        _options.scrollDepth > 0) &&
                    _heading == _Heading.header) {
                  _heading = _Heading.inline;
                }
              }),
            ),
            if (_options.textField)
              const Padding(
                padding: EdgeInsets.all(16),
                child: PrismTextField(
                  placeholder: 'Show the keyboard to test insets',
                ),
              ),
            PrismButton(
              key: const ValueKey('lab-reset'),
              label: 'Reset to native defaults',
              onPressed: () => setState(() {
                _options = ScaffoldLabOptions();
                _tab = 0;
                _segment = 0;
                _refreshed = 0;
                _heading = _Heading.automatic;
                _edge = _Edge.soft;
                _scrolling = _Scrolling.automatic;
                _accessory = false;
                _bottomBar = true;
                _twoCapsules = true;
                _badges = true;
                _refresh = true;
                _subtitle = false;
                _search = false;
              }),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: PrismButton(
                key: const ValueKey('lab-open-sheet'),
                label: 'Open the same page in a sheet',
                onPressed: () =>
                    Navigator.of(context, rootNavigator: true).push(
                      ShowcaseSheetRoute.fitted(
                        context,
                        scrollableBuilder: (_, controller) => ScaffoldLabPage(
                          sheet: true,
                          scrollController: controller,
                        ),
                      ),
                    ),
                child: const Text('Open in a Sheet'),
              ),
            ),
            if (_refreshed > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(
                  'Refreshed $_refreshed '
                  '${_refreshed == 1 ? 'time' : 'times'}.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: PrismColors.of(context).secondaryLabel,
                  ),
                ),
              ),
          ],
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.builder(
          itemCount: 24,
          itemBuilder: (context, i) => Container(
            height: 64,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            alignment: AlignmentDirectional.centerStart,
            decoration: BoxDecoration(
              color: HSLColor.fromAHSL(1, (i * 23) % 360, .7, .6).toColor(),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'Row $i: scroll it under the bar',
              style: const TextStyle(fontSize: 17, color: Color(0xFF111111)),
            ),
          ),
        ),
      ),
    ];
    final scaffold = PrismScaffold(
      sheet: widget.sheet,
      scrollController: widget.scrollController,
      style: _options.scaffold,
      placement: _options.placement,
      tabBarPlacement: _options.tabPlacement,
      resizeToAvoidBottomInset: _options.resize,
      scrollDepth: _options.scrollDepth,
      automaticallyImplyLeading:
          _options.implyLeading && _options.leadingKind != 2,
      trailing: _options.trailing
          ? PrismButton(label: 'Edit', onPressed: () {})
          : null,
      tabBarSearch: _options.tabs && _search
          ? const PrismTabBarSearch(placeholder: 'Search the lab')
          : null,
      tabBarAccessory: _options.tabs && _miniPlayer
          ? const _MiniPlayer()
          : null,
      tabBarMinimizeBehavior: _options.tabs && _minimizeTabs
          ? PrismTabBarMinimizeBehavior.onScrollDown
          : PrismTabBarMinimizeBehavior.never,
      tabBar: _options.tabs
          ? PrismTabBar(
              tabs: [
                const PrismTab(label: 'Home', icon: Icon(CupertinoIcons.house)),
                const PrismTab(
                  label: 'Saved',
                  icon: Icon(CupertinoIcons.bookmark),
                ),
                const PrismTab(
                  label: 'Profile',
                  icon: Icon(CupertinoIcons.person),
                ),
                if (_search)
                  const PrismTab(
                    label: 'Search',
                    icon: Icon(CupertinoIcons.search),
                    role: PrismTabRole.search,
                  ),
              ],
              selectedIndex: _tab,
              onSelected: (value) => setState(() => _tab = value),
            )
          : null,
      leading: _options.leadingKind == 2
          ? null
          : _options.leadingKind == 1
          ? PrismButton(
              onPressed: () {},
              label: 'Custom leading',
              child: const Icon(CupertinoIcons.star),
            )
          : widget.sheet
          ? PrismBackButton(
              close: true,
              onPressed: () => Navigator.of(context).pop(),
            )
          : null,
      navigationBarStyle: _options.navigation(
        switch (_scrolling) {
          _Scrolling.automatic => PrismMinimizationBehavior.automatic,
          _Scrolling.sticky => PrismMinimizationBehavior.never,
          _Scrolling.away ||
          _Scrolling.reveal => PrismMinimizationBehavior.onScrollDown,
        },
        _scrolling == _Scrolling.away
            ? PrismMinimizationRestoration.atScrollEdge
            : PrismMinimizationRestoration.automatic,
        titleDisplayMode: switch (_heading) {
          _Heading.automatic => PrismTitleDisplayMode.automatic,
          _Heading.large => PrismTitleDisplayMode.large,
          _Heading.inlineLarge => PrismTitleDisplayMode.inlineLarge,
          _Heading.inline || _Heading.header => PrismTitleDisplayMode.inline,
        },
      ),
      backgroundColor: switch (_options.background) {
        1 => colors.systemBackground,
        2 => colors.blue.withValues(alpha: .12),
        _ => colors.systemGroupedBackground,
      },
      title: switch (_options.titleKind) {
        0 => const Text('Scaffold Lab'),
        4 => null,
        _ => PrismTitle(
          avatar: _options.titleKind == 2 ? const _LabAvatar() : null,
          leading: _options.titleKind == 3 ? const _LabAvatar() : null,
          onPressed: () => setState(
            () => _options.titleKind = _options.titleKind == 3
                ? 1
                : _options.titleKind + 1,
          ),
          child: const Text('Scaffold Lab'),
        ),
      },
      subtitle: _subtitle ? const Text('Every page option, live') : null,
      largeTitle: (_heading == _Heading.automatic || _heading == _Heading.large)
          ? const Text('Scaffold Lab')
          : null,
      header:
          !_options.bodyMode &&
              _options.scrollDepth == 0 &&
              _heading == _Heading.header
          ? Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Scaffold Lab',
                    style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'A header of your own that scrolls away under the bar.',
                    style: TextStyle(
                      fontSize: 15,
                      color: PrismColors.of(context).secondaryLabel,
                    ),
                  ),
                ],
              ),
            )
          : null,
      toolbar: _twoCapsules
          ? [
              PrismToolbarGroup(
                placement: _options.actionPlacement,
                items: [inbox],
              ),
              PrismToolbarGroup(
                placement: _options.actionPlacement,
                items: [share, more],
              ),
            ]
          : [inbox, share, more],
      scrollEdge: _edge != _Edge.off,
      scrollEdgeStyle: _options.edge(
        _edge == _Edge.hard
            ? PrismScrollEdgeVariant.hard
            : PrismScrollEdgeVariant.soft,
        colors,
      ),
      accessory: _accessory
          ? PreferredSize(
              key: const ValueKey('lab-accessory'),
              preferredSize: Size.fromHeight(
                _options.n('accessoryHeight') ?? 48,
              ),
              child: Center(
                child: PrismSegmentedControl<int>(
                  selectedValue: _segment,
                  style: const PrismSegmentedStyle(
                    sizing: PrismSegmentedSizing.fitLabels,
                  ),
                  onValueChanged: (v) => setState(() => _segment = v),
                  children: const {
                    0: Text('Overview'),
                    1: Text('Activity'),
                    2: Text('Notes'),
                  },
                ),
              ),
            )
          : null,
      onRefresh: _refresh && !_options.bodyMode && _options.scrollDepth == 0
          ? () async {
              await Future<void>.delayed(const Duration(milliseconds: 900));
              if (mounted) setState(() => _refreshed++);
            }
          : null,
      bottomBar: _bottomBar
          ? Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: PrismButton(
                key: const ValueKey('lab-bottom-action'),
                label: 'Primary action',
                onPressed: () {},
                child: const Text('Continue'),
              ),
            )
          : null,
      body: _options.bodyMode || _options.scrollDepth > 0
          ? (_options.scrollDepth > 0
                ? PageView(children: [_bodyScroll(content)])
                : _bodyScroll(content))
          : null,
      slivers: _options.bodyMode || _options.scrollDepth > 0 ? null : content,
    );
    final preview = _options.sliverAppBar
        ? PrismScaffold(
            sheet: widget.sheet,
            backgroundColor: scaffold.backgroundColor,
            placement: scaffold.placement,
            style: scaffold.style,
            bottomBar: scaffold.bottomBar,
            tabBar: scaffold.tabBar,
            tabBarSearch: scaffold.tabBarSearch,
            tabBarAccessory: scaffold.tabBarAccessory,
            tabBarMinimizeBehavior: scaffold.tabBarMinimizeBehavior,
            tabBarPlacement: scaffold.tabBarPlacement,
            resizeToAvoidBottomInset: scaffold.resizeToAvoidBottomInset,
            automaticallyImplyLeading: false,
            body: Builder(
              builder: (context) => CustomScrollView(
                controller: widget.scrollController,
                slivers: [
                  PrismSliverAppBar(
                    title: scaffold.title,
                    largeTitle: scaffold.largeTitle,
                    subtitle: scaffold.subtitle,
                    sheet: widget.sheet,
                    leading: scaffold.leading,
                    automaticallyImplyLeading:
                        scaffold.automaticallyImplyLeading,
                    toolbar: scaffold.toolbar,
                    trailing: scaffold.trailing,
                    accessory: scaffold.accessory,
                    backgroundColor: scaffold.backgroundColor,
                    scrollEdge: scaffold.scrollEdge,
                    scrollEdgeStyle: scaffold.scrollEdgeStyle,
                    navigationBarStyle: scaffold.navigationBarStyle,
                  ),
                  if (scaffold.onRefresh != null)
                    CupertinoSliverRefreshControl(
                      onRefresh: scaffold.onRefresh,
                    ),
                  if (scaffold.header != null)
                    SliverToBoxAdapter(child: scaffold.header),
                  SliverPadding(
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.paddingOf(context).bottom,
                    ),
                    sliver: SliverMainAxisGroup(slivers: content),
                  ),
                ],
              ),
            ),
          )
        : scaffold;
    return Directionality(
      textDirection: _options.rtl
          ? TextDirection.rtl
          : Directionality.of(context),
      child: preview,
    );
  }
}

class _LabAvatar extends StatelessWidget {
  const new();
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: PrismColors.of(context).teal,
      shape: BoxShape.circle,
    ),
    child: const Center(
      child: Text('L', style: TextStyle(color: Color(0xFFFFFFFF))),
    ),
  );
}

class _MiniPlayer extends StatefulWidget {
  const new();

  @override
  State<_MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends State<_MiniPlayer> {
  var _playing = false;

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final inline =
        PrismTabBarAccessoryPlacement.of(context) ==
        PrismTabBarAccessoryPlacement.inline;
    return Padding(
      key: const ValueKey('lab-mini-player'),
      padding: const EdgeInsetsDirectional.only(start: 6, end: 4),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.pink,
              borderRadius: BorderRadius.circular(8),
            ),
            child: const SizedBox.square(
              dimension: 36,
              child: Icon(
                CupertinoIcons.music_note,
                size: 18,
                color: Color(0xFFFFFFFF),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Glass Horizons',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                if (!inline)
                  Text(
                    'The Refractions',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: colors.secondaryLabel,
                    ),
                  ),
              ],
            ),
          ),
          PrismButton(
            key: const ValueKey('lab-mini-player-play'),
            variant: PrismButtonVariant.borderless,
            label: _playing ? 'Pause' : 'Play',
            onPressed: () => setState(() => _playing = !_playing),
            child: Icon(
              _playing ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill,
            ),
          ),
          if (!inline)
            PrismButton(
              variant: PrismButtonVariant.borderless,
              label: 'Next',
              onPressed: () {},
              child: const Icon(CupertinoIcons.forward_fill),
            ),
        ],
      ),
    );
  }
}
