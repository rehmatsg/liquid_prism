import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/physics.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

import 'package:liquid_prism_example/showcase/conversation_page.dart';
import 'package:liquid_prism_example/showcase/header_page.dart';
import 'package:liquid_prism_example/showcase/input_demos.dart';
import 'package:liquid_prism_example/showcase/model.dart';
import 'package:liquid_prism_example/showcase/package_features_demo.dart';
import 'package:liquid_prism_example/showcase/platform_demo.dart';
import 'package:liquid_prism_example/showcase/refresh_page.dart';
import 'package:liquid_prism_example/showcase/scaffold_lab_page.dart';
import 'package:liquid_prism_example/showcase/search_page.dart';
import 'package:liquid_prism_example/showcase/sliver_bar_page.dart';
import 'package:liquid_prism_example/showcase/widgets.dart';

/// An interactive lens for exploring glass materials and optics.
class LensPlayground extends StatefulWidget {
  /// Creates a [LensPlayground].
  const new({super.key, required this.model, this.expert = false, this.glass});

  /// Shared showcase appearance and interaction state.
  final ShowcaseModel model;

  /// Whether to show advanced optics controls.
  final bool expert;

  /// The optional glass material override for the lens.
  final PrismGlass? glass;
  @override
  State<LensPlayground> createState() => _LensPlaygroundState();
}

class _LensPlaygroundState extends State<LensPlayground> {
  Offset position = const Offset(.5, .5);
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = (constraints.maxWidth - 44).clamp(80.0, 200.0);
      final titleStyle = TextStyle(
        color: PrismColors.light.label,
        fontSize: 19,
        fontWeight: FontWeight.w600,
        letterSpacing: -.6,
      );
      final captionStyle = TextStyle(
        fontSize: 11,
        color: PrismColors.light.label,
      );
      double textHeight(String text, TextStyle style) {
        final painter = TextPainter(
          text: TextSpan(
            text: text,
            style: DefaultTextStyle.of(context).style.merge(style),
          ),
          textScaler: MediaQuery.textScalerOf(context),
          textDirection: Directionality.of(context),
        )..layout(maxWidth: width - 28);
        final height = painter.height;
        painter.dispose();
        return height;
      }

      final height =
          MediaQuery.textScalerOf(context).scale(30) +
          textHeight('A new view.', titleStyle) +
          textHeight('Hold. Move. Explore.', captionStyle) +
          49;
      final canvasHeight = height + 130;
      final travelX = (constraints.maxWidth - width - 24).clamp(
        0.0,
        double.infinity,
      );
      final travelY = canvasHeight - height - 24;
      return ClipPath(
        clipper: const CanvasClip(),
        child: SizedBox(
          height: canvasHeight,
          child: Art(
            variant: widget.model.wallpaper,
            child: Stack(
              children: [
                Positioned(
                  left: 20,
                  top: 18,
                  child: Text(
                    'DRAG THE GLASS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                      color: Art.inks[widget.model.wallpaper],
                    ),
                  ),
                ),
                Positioned(
                  left: 12 + position.dx * travelX,
                  top: 12 + position.dy * travelY,
                  child: Semantics(
                    label: 'Draggable glass preview',
                    child: GestureDetector(
                      onPanUpdate: (details) => setState(
                        () => position = Offset(
                          travelX == 0
                              ? 0
                              : (position.dx + details.delta.dx / travelX)
                                    .clamp(0, 1),
                          (position.dy + details.delta.dy / travelY).clamp(
                            0,
                            1,
                          ),
                        ),
                      ),
                      child: SizedBox(
                        width: width,
                        height: height,
                        child: PrismSurface(
                          key: const ValueKey('studio-lens'),
                          glass: widget.glass ?? widget.model.glass,
                          optics: widget.expert
                              ? PrismOptics(
                                  frost: widget.model.frost,
                                  refraction: widget.model.refraction,
                                  tint: widget.model.tint.withValues(
                                    alpha: .08,
                                  ),
                                )
                              : null,
                          shape: const PrismShape.rect(cornerRadius: 28),
                          child: Center(
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    CupertinoIcons.cube,
                                    size: 30,
                                    color: PrismColors.light.label,
                                  ),
                                  const SizedBox(height: 10),
                                  Text('A new view.', style: titleStyle),
                                  const SizedBox(height: 5),
                                  Text(
                                    'Hold. Move. Explore.',
                                    style: captionStyle,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 18,
                  bottom: 17,
                  child: Icon(
                    CupertinoIcons.move,
                    size: 19,
                    color: Art.inks[widget.model.wallpaper].withValues(
                      alpha: .65,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// An interactive preview of a component category.
class ComponentPreview extends StatefulWidget {
  /// Creates a [ComponentPreview].
  const new({super.key, required this.kind, required this.model});

  /// The component category to display.
  final ComponentKind kind;

  /// Shared showcase appearance and interaction state.
  final ShowcaseModel model;
  @override
  State<ComponentPreview> createState() => _ComponentPreviewState();
}

class _ComponentPreviewState extends State<ComponentPreview> {
  int selectedTab = 0;
  int selectedSurface = 0;
  int actions = 0;
  bool extraAction = false;
  String query = '';
  String menuResult = 'Choose something. See what happens.';
  ShowcaseModel get m => widget.model;
  @override
  Widget build(BuildContext context) {
    if (widget.kind == ComponentKind.stretchMerge) {
      return _LiquidMergeAndStretchDemo(model: m);
    }
    if (widget.kind == ComponentKind.surfaces) {
      return Column(
        children: [
          LensPlayground(
            model: m,
            glass: selectedSurface == 0
                ? PrismGlass.regular
                : selectedSurface == 1
                ? PrismGlass.clear
                : selectedSurface == 2
                ? PrismGlass.regular.tint(m.tint.withValues(alpha: .3))
                : PrismGlass.identity,
          ),
          const SizedBox(height: 16),
          PrismGroup(
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (var i = 0; i < 4; i++)
                  PrismButton(
                    label: 'Select surface $i',
                    selected: selectedSurface == i,
                    onPressed: () => setState(() => selectedSurface = i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 14,
                            height: 14,
                            child: selectedSurface == i
                                ? const Icon(
                                    CupertinoIcons.check_mark,
                                    size: 14,
                                  )
                                : null,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            ['Regular', 'Clear', 'Tinted', 'Identity'][i],
                            style: const TextStyle(fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    }
    return ArtCanvas(
      variant: m.wallpaper,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'LIVE PREVIEW',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 24),
          ...switch (widget.kind) {
            ComponentKind.buttons => [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  PrismButton(
                    label: 'Add a tap',
                    onPressed: () => m.change(() => m.taps++),
                    child: const Text('Glass'),
                  ),
                  PrismButton(
                    label: 'Add a prominent tap',
                    variant: PrismButtonVariant.prominent,
                    onPressed: () => m.change(() => m.taps++),
                    child: const Text('Prominent'),
                  ),
                  PrismButton(
                    label: 'Favorite',
                    selected: m.favorite,
                    style: const PrismButtonStyle(
                      shape: PrismShape.circle,
                      padding: EdgeInsets.all(15),
                    ),
                    onPressed: () => m.change(() => m.favorite = !m.favorite),
                    child: Icon(
                      m.favorite
                          ? CupertinoIcons.heart_fill
                          : CupertinoIcons.heart,
                      size: 22,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              Text(
                '${m.taps} ${m.taps == 1 ? 'tap' : 'taps'}',
                style: const TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Press and hold any button.',
                style: TextStyle(fontSize: 13),
              ),
            ],
            ComponentKind.switches => [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Let it glow',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  PrismSwitch(
                    label: 'Let it glow',
                    value: m.enabled,
                    onChanged: (v) => m.change(() => m.enabled = v),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Icon(
                m.enabled
                    ? CupertinoIcons.sun_max_fill
                    : CupertinoIcons.moon_fill,
                size: 52,
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  m.enabled ? 'A brighter outlook.' : 'A moment of quiet.',
                  style: const TextStyle(fontSize: 15),
                ),
              ),
            ],
            ComponentKind.sliders => [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Just the right amount.',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    '${(m.level * 100).round()}%',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              PrismSlider(
                key: const ValueKey('component-slider'),
                label: 'Intensity',
                value: m.level,
                onChanged: (v) => m.change(() => m.level = v),
              ),
              const SizedBox(height: 20),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(CupertinoIcons.sun_min, size: 19),
                  Icon(CupertinoIcons.sun_max, size: 25),
                ],
              ),
            ],
            ComponentKind.segments => [
              PrismSegmentedControl<int>(
                label: 'Perspective',
                selectedValue: m.segment,
                onValueChanged: (v) => m.change(() => m.segment = v),
                children: const {
                  0: Text('Day'),
                  1: Text('Dusk'),
                  2: Text('Night'),
                },
              ),
              const SizedBox(height: 30),
              Icon(
                [
                  CupertinoIcons.sun_max,
                  CupertinoIcons.sunset,
                  CupertinoIcons.moon_stars,
                ][m.segment],
                size: 50,
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  [
                    'Start with a little light.',
                    'Take the scenic route.',
                    'Find your quiet moment.',
                  ][m.segment],
                  style: const TextStyle(fontSize: 15),
                ),
              ),
            ],
            ComponentKind.tabs => [
              const Text(
                'Take a different path.',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              Text(
                [
                  'Discover something new.',
                  'Keep what speaks to you.',
                  'Make yourself at home.',
                ][selectedTab],
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 30),
              PrismTabBar(
                selectedIndex: selectedTab,
                onSelected: (v) => setState(() => selectedTab = v),
                tabs: _demoTabs,
              ),
              const SizedBox(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Expanded(
                    child: Text(
                      'Beside the iPhone Duo sensor bar, the same tabs '
                      'stack into an icon-only rail. Hold the pill and '
                      'glide in either direction.',
                      style: TextStyle(fontSize: 13, height: 1.35),
                    ),
                  ),
                  const SizedBox(width: 16),
                  PrismTabBar(
                    key: const ValueKey('demo-rail'),
                    axis: Axis.vertical,
                    selectedIndex: selectedTab,
                    onSelected: (v) => setState(() => selectedTab = v),
                    tabs: _demoTabs,
                  ),
                ],
              ),
            ],
            ComponentKind.toolbar => [
              const Text(
                'A little group effort.',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 26),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: PrismToolbar(
                  key: const ValueKey('demo-toolbar'),
                  size: PrismToolbarSize.navigation,
                  content: [
                    PrismToolbarGroup(
                      items: [
                        if (extraAction)
                          PrismToolbarItem(
                            icon: const Icon(CupertinoIcons.star),
                            label: 'Star',
                            width: 42 + 1 / 3,
                            onPressed: () => setState(() => actions++),
                          ),
                      ],
                    ),
                    PrismToolbarGroup(
                      items: [
                        PrismToolbarItem(
                          key: const ValueKey('toggle-star'),
                          icon: Icon(
                            extraAction
                                ? CupertinoIcons.minus_circle
                                : CupertinoIcons.plus_circle,
                          ),
                          label: extraAction ? 'Remove star' : 'Add star',
                          onPressed: () =>
                              setState(() => extraAction = !extraAction),
                        ),
                        PrismToolbarItem(
                          icon: const Icon(CupertinoIcons.share),
                          label: 'Share',
                          width: 38 + 2 / 3,
                          onPressed: () => setState(() => actions++),
                        ),
                        if (extraAction)
                          PrismToolbarItem(
                            icon: const Icon(CupertinoIcons.square_pencil),
                            label: 'Compose',
                            onPressed: () => setState(() => actions++),
                          ),
                        PrismToolbarItem.menu(
                          icon: const Icon(CupertinoIcons.ellipsis),
                          label: 'More',
                          menu: _actionMenu(),
                          onSelected: _menuSelected,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.centerLeft,
                child: PrismToolbar.group(
                  items: [
                    PrismToolbarItem(
                      icon: const Icon(CupertinoIcons.chevron_left),
                      label: 'Previous',
                      onPressed: () => setState(() => actions++),
                    ),
                    PrismToolbarItem(
                      icon: const Icon(CupertinoIcons.chevron_right),
                      label: 'Next',
                      onPressed: () => setState(() => actions++),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text(
                      '$actions actions. Tap the plus to add items and a '
                      'group. Hold an icon to lift its capsule. In a side '
                      'rail, groups stack vertically.',
                      style: const TextStyle(fontSize: 13, height: 1.35),
                    ),
                  ),
                  const SizedBox(width: 16),
                  PrismToolbar.group(
                    axis: Axis.vertical,
                    items: [
                      PrismToolbarItem(
                        icon: const Icon(CupertinoIcons.heart),
                        label: 'Like',
                        onPressed: () => setState(() => actions++),
                      ),
                      PrismToolbarItem(
                        icon: const Icon(CupertinoIcons.bookmark),
                        label: 'Bookmark',
                        onPressed: () => setState(() => actions++),
                      ),
                    ],
                  ),
                ],
              ),
            ],
            ComponentKind.scrollEdges => [
              const Text(
                'Soft where it meets the bar.',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              const Text(
                'Scroll the list. The bar’s glass stays clear of the blur.',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 20),
              ScrollEdgePreview(model: m),
              const SizedBox(height: 20),
              const PackageFeaturesDemo(),
              const SizedBox(height: 20),
              const Text(
                'A scroll fade softens whichever edge content runs past.',
                style: TextStyle(fontSize: 13, height: 1.35),
              ),
              const SizedBox(height: 12),
              const ScrollFadePreview(),
            ],
            ComponentKind.pages => [
              const Text(
                'A page in a few lines.',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              const Text(
                'Each page below is one PrismScaffold or sliver bar, '
                'with no scroll view, padding or grouping of its own.',
                style: TextStyle(fontSize: 14, height: 1.35),
              ),
              const SizedBox(height: 20),
              for (final (key, title, label, page)
                  in <(String, String, String, Widget)>[
                    (
                      'open-scaffold-lab',
                      'Scaffold Lab',
                      'Switch every page option live',
                      const ScaffoldLabPage(),
                    ),
                    (
                      'open-refresh-feed',
                      'Pull to Refresh',
                      'A drop from the Dynamic Island, a notch or the top edge',
                      const RefreshFeedPage(),
                    ),
                    (
                      'open-refresh-gallery',
                      'Refresh a Body',
                      'The same pull on your own scroll view, '
                          'over dark content',
                      const RefreshGalleryPage(),
                    ),
                    (
                      'open-header-page',
                      'Header Page',
                      'A header that scrolls away and a bottom bar',
                      const HeaderPage(),
                    ),
                    (
                      'open-conversation',
                      'Conversation',
                      'A reversed chat under the bars, with a growing composer',
                      const ConversationPage(),
                    ),
                    (
                      'open-sliver-bar',
                      'Sliver App Bar',
                      'The bar inside your own CustomScrollView',
                      const SliverBarPage(),
                    ),
                    (
                      'open-search-page-2',
                      'Search Page',
                      'A fixed search field with an always-visible close',
                      SearchPage(model: m),
                    ),
                  ]) ...[
                PrismButton(
                  key: ValueKey(key),
                  label: label,
                  onPressed: () =>
                      Navigator.of(context)
                          .push<void>(CupertinoPageRoute(builder: (_) => page)),
                  child: Text(title),
                ),
                const SizedBox(height: 12),
              ],
            ],
            ComponentKind.menus => [
              const Text(
                'A familiar kind of magic.',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              const Text(
                'Your glass trigger. The system’s popup.',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 14,
                runSpacing: 14,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  PrismButton.menu(
                    key: const ValueKey('native-menu-button'),
                    label: 'Open native menu',
                    menu: _actionMenu(),
                    variant: PrismButtonVariant.prominent,
                    onSelected: _menuSelected,
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(child: Text('Choose an action')),
                        SizedBox(width: 8),
                        Icon(CupertinoIcons.chevron_down, size: 16),
                      ],
                    ),
                  ),
                  PrismToolbar.group(
                    items: [
                      PrismToolbarItem.menu(
                        key: const ValueKey('native-menu-toolbar'),
                        icon: const Icon(CupertinoIcons.ellipsis),
                        label: 'Open toolbar menu',
                        menu: _actionMenu(),
                        onSelected: _menuSelected,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 22),
              PrismMenuRegion(
                key: const ValueKey('native-context-menu'),
                trigger: PrismMenuTrigger.longPress,
                anchor: PrismMenuAnchorMode.tapPoint,
                menu: _actionMenu(),
                onSelected: _menuSelected,
                child: const PrismSurface(
                  shape: PrismShape.rect(cornerRadius: 18),
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Icon(CupertinoIcons.hand_draw, size: 23),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Hold here for a context menu',
                            style: TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(menuResult, style: const TextStyle(fontSize: 13)),
            ],
            ComponentKind.search => [
              const Text(
                'What’s on your mind?',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 22),
              PrismSearchField(
                key: const ValueKey('demo-search'),
                placeholder: 'Search your ideas',
                onChanged: (v) => setState(() => query = v),
              ),
              const SizedBox(height: 22),
              Text(
                query.isEmpty
                    ? 'Try typing “a fresh start”.'
                    : 'Looking for “$query”',
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 22),
              PrismButton(
                key: const ValueKey('open-search-page'),
                label: 'Open the search page',
                onPressed: () => Navigator.of(context).push<void>(
                  CupertinoPageRoute(builder: (_) => SearchPage(model: m)),
                ),
                child: const Text('Search Page'),
              ),
            ],
            ComponentKind.textFields => const [TextFieldsDemo()],
            ComponentKind.forms => const [FormsDemo()],
            ComponentKind.tooltips => const [TooltipsDemo()],
            ComponentKind.platform => const [PlatformDemo()],
            ComponentKind.surfaces || ComponentKind.stretchMerge => <Widget>[],
          },
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  static const _demoTabs = [
    PrismTab(label: 'Discover', icon: Icon(CupertinoIcons.compass)),
    PrismTab(label: 'Saved', icon: Icon(CupertinoIcons.bookmark)),
    PrismTab(label: 'Home', icon: Icon(CupertinoIcons.house)),
  ];

  void _menuSelected(Object? value) {
    if (mounted && value != null) {
      setState(() => menuResult = 'Selected: $value');
    }
  }

  PrismMenu _actionMenu() => PrismMenu(
    children: [
      PrismMenuAction<String>(
        id: 'menu-favorite',
        title: m.favorite ? 'Remove favorite' : 'Add to favorites',
        value: 'Favorite',
        icon: const PrismMenuSfSymbol('heart'),
        state: m.favorite
            ? PrismMenuElementState.on
            : PrismMenuElementState.off,
        onSelected: () => m.change(() => m.favorite = !m.favorite),
      ),
      PrismMenuAction<String>(
        id: 'menu-new',
        title: 'A new idea',
        value: 'A new idea',
        icon: const PrismMenuSfSymbol('sparkles'),
        onSelected: () => m.change(() => m.taps++),
      ),
      const PrismMenuDivider(),
      PrismSubmenu(
        title: 'Artwork',
        icon: const PrismMenuSfSymbol('photo'),
        singleSelection: true,
        children: [
          for (var i = 0; i < 3; i++)
            PrismMenuAction<String>(
              id: 'menu-art-$i',
              title: ['Meadow', 'Dusk', 'Apricot'][i],
              value: ['Meadow', 'Dusk', 'Apricot'][i],
              state: m.wallpaper == i
                  ? PrismMenuElementState.on
                  : PrismMenuElementState.off,
              onSelected: () => m.change(() => m.wallpaper = i),
            ),
        ],
      ),
      PrismMenuSection(
        title: 'On opening',
        children: [
          PrismMenuDeferred(
            id: 'menu-deferred',
            loader: () async => [
              PrismMenuAction<String>(
                id: 'menu-count',
                title: '${m.taps} ideas so far',
                value: 'Idea count',
                icon: const PrismMenuSfSymbol('lightbulb'),
              ),
            ],
          ),
        ],
      ),
      const PrismMenuAction<String>(
        id: 'menu-unavailable',
        title: 'Coming soon',
        enabled: false,
        icon: PrismMenuSfSymbol('clock'),
      ),
      const PrismMenuDivider(),
      PrismMenuAction<String>(
        id: 'menu-reset',
        title: 'Reset this demo',
        value: 'Demo reset',
        destructive: true,
        icon: const PrismMenuSfSymbol('arrow.counterclockwise'),
        onSelected: () => m.change(() {
          m.taps = 0;
          m.favorite = false;
        }),
      ),
    ],
  );
}

/// A scrolling demo of glass bars and edge effects.
class ScrollEdgePreview extends StatefulWidget {
  /// Creates a [ScrollEdgePreview].
  const new({super.key, required this.model});

  /// Shared showcase appearance and interaction state.
  final ShowcaseModel model;
  @override
  State<ScrollEdgePreview> createState() => _ScrollEdgePreviewState();
}

class _ScrollEdgePreviewState extends State<ScrollEdgePreview> {
  final controller = ScrollController();
  int likes = 0;
  bool hard = false;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ink = Art.inks[widget.model.wallpaper];
    const barHeight = 60.0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 300,
        child: PrismGroup(
          child: Stack(
            fit: StackFit.expand,
            children: [
              ListView.builder(
                key: const ValueKey('scroll-edge-list'),
                controller: controller,
                padding: const EdgeInsets.fromLTRB(12, barHeight + 8, 12, 12),
                itemCount: 24,
                itemBuilder: (context, index) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: ink.withValues(alpha: index.isEven ? .85 : .6),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 16,
                      ),
                      child: Text(
                        'Row ${index + 1} stays sharp until it meets the bar',
                        style: const TextStyle(
                          color: Color(0xFFFFFFFF),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: barHeight,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AnimatedBuilder(
                      animation: controller,
                      builder: (context, _) => PrismScrollEdge(
                        progress: PrismScrollEdge.progressFor(
                          controller.hasClients ? controller.offset : 0,
                        ),
                        color: Art.backgrounds[widget.model.wallpaper],
                        style: PrismScrollEdgeStyle(
                          variant: hard
                              ? PrismScrollEdgeVariant.hard
                              : PrismScrollEdgeVariant.soft,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Row(
                        children: [
                          PrismToolbar.group(
                            size: PrismToolbarSize.navigation,
                            items: [
                              PrismToolbarItem(
                                icon: const Icon(CupertinoIcons.chevron_back),
                                label: 'Back to top',
                                onPressed: () => controller.animateTo(
                                  0,
                                  duration: const Duration(milliseconds: 350),
                                  curve: Curves.easeOutCubic,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          PrismToolbar.group(
                            size: PrismToolbarSize.navigation,
                            items: [
                              PrismToolbarItem(
                                icon: Icon(
                                  likes.isOdd
                                      ? CupertinoIcons.heart_fill
                                      : CupertinoIcons.heart,
                                ),
                                label: 'Like',
                                onPressed: () => setState(() => likes++),
                              ),
                              PrismToolbarItem(
                                icon: Icon(
                                  hard
                                      ? CupertinoIcons
                                            .rectangle_compress_vertical
                                      : CupertinoIcons
                                            .rectangle_expand_vertical,
                                ),
                                label: hard ? 'Soft edge' : 'Hard edge',
                                onPressed: () => setState(() => hard = !hard),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A scrolling demo of fading content at viewport edges.
class ScrollFadePreview extends StatelessWidget {
  /// Creates a [ScrollFadePreview].
  const new({super.key});
  static const _names = [
    'Meadow',
    'Dusk',
    'Apricot',
    'Harbor',
    'Moss',
    'Ember',
    'Slate',
    'Lilac',
    'Sand',
    'Tide',
    'Fern',
    'Plum',
    'Clay',
    'Mist',
  ];
  @override
  Widget build(BuildContext context) {
    final ink = DefaultTextStyle.of(context).style.color!;
    return SizedBox(
      height: 44,
      child: PrismScrollEdge.fade(
        key: const ValueKey('scroll-fade'),
        axis: Axis.horizontal,
        extent: 48,
        sigma: 3,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _names.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, index) => DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(color: ink.withValues(alpha: .35)),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: Text(
                  _names[index],
                  style: const TextStyle(fontSize: 14),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LiquidMergeAndStretchDemo extends StatefulWidget {
  const new({required this.model});

  final ShowcaseModel model;

  @override
  State<_LiquidMergeAndStretchDemo> createState() =>
      _LiquidMergeAndStretchDemoState();
}

class _LiquidMergeAndStretchDemoState extends State<_LiquidMergeAndStretchDemo>
    with SingleTickerProviderStateMixin {
  static const _blue = (Offset(-66, -16), 30.0);
  static const _green = (Offset(-2, 48), 26.0);
  static const _orbRadius = 30.0;

  double _spacing = 40;
  double _gap = 8;
  Offset _orbOffset = const Offset(72, 0);
  Offset _snapFrom = Offset.zero;
  Offset _snapTo = Offset.zero;
  late final AnimationController _snap =
      AnimationController.unbounded(vsync: this)..addListener(
        () => setState(
          () => _orbOffset = Offset.lerp(_snapFrom, _snapTo, _snap.value)!,
        ),
      );

  @override
  void dispose() {
    _snap.dispose();
    super.dispose();
  }

  Offset _bounded(Offset offset, double width) => Offset(
    offset.dx.clamp(32 - width / 2, width / 2 - 32),
    offset.dy.clamp(-52.0, 52.0),
  );

  void _settleOrb(double width) {
    final apart = _spacing * .8;
    var nearest = _blue;
    var nearestGap = double.infinity;
    for (final shape in [_blue, _green]) {
      final gap = (_orbOffset - shape.$1).distance - _orbRadius - shape.$2;
      if (gap < nearestGap) {
        nearest = shape;
        nearestGap = gap;
      }
    }
    final joined = _spacing * .12;
    if (nearestGap >= apart || nearestGap <= joined) return;
    final target = nearestGap < _spacing * .3 ? joined : apart;
    final away = _orbOffset - nearest.$1;
    final direction = away.distance < .01
        ? const Offset(1, 0)
        : away / away.distance;
    _snapFrom = _orbOffset;
    _snapTo = _bounded(
      nearest.$1 + direction * (_orbRadius + nearest.$2 + target),
      width,
    );
    _snap.value = 0;
    _snap.animateWith(
      SpringSimulation(
        SpringDescription.withDurationAndBounce(
          duration: const Duration(milliseconds: 420),
          bounce: .28,
        ),
        0,
        1,
        0,
      ),
    );
  }

  void _openStretchableSheet(BuildContext context) {
    final colors = PrismColors.of(context);
    showCupertinoModalPopup<void>(
      context: context,
      builder: (sheetContext) => PrismStretch(
        physics: PrismStretchPhysics.sheet,
        alignment: Alignment.bottomCenter,
        allowDown: false,
        allowLeft: false,
        allowRight: false,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: -64,
              height: 68,
              child: ColoredBox(color: colors.cell),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: colors.cell,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: colors.secondaryLabel.withValues(alpha: .35),
                          borderRadius: BorderRadius.circular(2.5),
                        ),
                        child: const SizedBox(width: 38, height: 5),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Stretchable Bottom Sheet',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: colors.label,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Drag upwards to feel direct iOS rubber-band '
                        'resistance powered by PrismStretchPhysics.sheet.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          color: colors.secondaryLabel,
                        ),
                      ),
                      const SizedBox(height: 24),
                      PrismButton(
                        label: 'Close sheet',
                        variant: PrismButtonVariant.prominent,
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        child: const Text('Done'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.model;
    final colors = PrismColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ArtCanvas(
          variant: m.wallpaper,
          child: Column(
            children: [
              const Text(
                'DRAG ORB TO MERGE',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final center = Offset(constraints.maxWidth / 2, 84);
                  final width = constraints.maxWidth;
                  final orbCenter = center + _bounded(_orbOffset, width);
                  return SizedBox(
                    height: 168,
                    child: PrismGroup(
                      spacing: _spacing,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned(
                            left: center.dx + _blue.$1.dx - _blue.$2,
                            top: center.dy + _blue.$1.dy - _blue.$2,
                            child: PrismSurface(
                              glass: PrismGlass.regular
                                  .tint(colors.blue)
                                  .interactive(),
                              shape: PrismShape.circle,
                              child: const SizedBox(
                                width: 60,
                                height: 60,
                                child: Icon(
                                  CupertinoIcons.star_fill,
                                  color: Color(0xFFFFFFFF),
                                  size: 24,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: center.dx + _green.$1.dx - _green.$2,
                            top: center.dy + _green.$1.dy - _green.$2,
                            child: PrismSurface(
                              glass: PrismGlass.regular
                                  .tint(colors.green)
                                  .interactive(),
                              shape: PrismShape.circle,
                              child: const SizedBox(
                                width: 52,
                                height: 52,
                                child: Icon(
                                  CupertinoIcons.sparkles,
                                  color: Color(0xFFFFFFFF),
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: orbCenter.dx - 30,
                            top: orbCenter.dy - 30,
                            child: GestureDetector(
                              onPanStart: (_) => _snap.stop(),
                              onPanUpdate: (details) => setState(
                                () => _orbOffset = _bounded(
                                  _orbOffset + details.delta,
                                  width,
                                ),
                              ),
                              onPanEnd: (_) => _settleOrb(width),
                              onPanCancel: () => _settleOrb(width),
                              child: PrismSurface(
                                glass: PrismGlass.regular
                                    .tint(colors.pink)
                                    .interactive(),
                                shape: PrismShape.circle,
                                child: const SizedBox(
                                  width: 60,
                                  height: 60,
                                  child: Icon(
                                    CupertinoIcons.heart_fill,
                                    color: Color(0xFFFFFFFF),
                                    size: 24,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              PrismGroup(
                spacing: _spacing,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PrismSurface(
                      glass: PrismGlass.regular.interactive(),
                      shape: PrismShape.capsule,
                      child: const SizedBox(
                        width: 108,
                        height: 48,
                        child: Center(
                          child: Text(
                            'Drag me',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: _gap),
                    PrismSurface(
                      glass: PrismGlass.regular.tint(colors.blue).interactive(),
                      shape: PrismShape.circle,
                      child: const SizedBox(
                        width: 48,
                        height: 48,
                        child: Icon(
                          CupertinoIcons.plus,
                          color: Color(0xFFFFFFFF),
                          size: 22,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text('Gap', style: TextStyle(fontSize: 13)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PrismSlider(
                      value: _gap,
                      min: -6,
                      max: 36,
                      label: 'Merge gap',
                      onChanged: (value) => setState(() => _gap = value),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  const Text('Spacing', style: TextStyle(fontSize: 13)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: PrismSlider(
                      value: _spacing,
                      min: 0,
                      max: 60,
                      label: 'Merge spacing',
                      onChanged: (value) => setState(() => _spacing = value),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        PrismStretch(
          physics: PrismStretchPhysics.sheet,
          alignment: Alignment.bottomCenter,
          allowDown: false,
          allowLeft: false,
          allowRight: false,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.cell,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.secondaryLabel.withValues(alpha: .35),
                      borderRadius: BorderRadius.circular(2.5),
                    ),
                    child: const SizedBox(width: 36, height: 5),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Pull this card up to stretch (non-glass)',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 14),
                  PrismButton(
                    label: 'Open stretchable sheet',
                    onPressed: () => _openStretchableSheet(context),
                    child: const Text('Open Stretchable Sheet'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
