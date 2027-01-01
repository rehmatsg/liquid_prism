import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demos/badges_demo.dart';
import 'package:liquid_prism_example/features/components/demos/buttons_demo.dart';
import 'package:liquid_prism_example/features/components/demos/color_wells_demo.dart';
import 'package:liquid_prism_example/features/components/demos/custom_controls_demo.dart';
import 'package:liquid_prism_example/features/components/demos/forms_demo.dart';
import 'package:liquid_prism_example/features/components/demos/groups_demo.dart';
import 'package:liquid_prism_example/features/components/demos/haptics_demo.dart';
import 'package:liquid_prism_example/features/components/demos/lenses_demo.dart';
import 'package:liquid_prism_example/features/components/demos/menus_demo.dart';
import 'package:liquid_prism_example/features/components/demos/pages_demo.dart';
import 'package:liquid_prism_example/features/components/demos/platform_demo.dart';
import 'package:liquid_prism_example/features/components/demos/refresh_demo.dart';
import 'package:liquid_prism_example/features/components/demos/scroll_edges_demo.dart';
import 'package:liquid_prism_example/features/components/demos/search_demo.dart';
import 'package:liquid_prism_example/features/components/demos/segmented_demo.dart';
import 'package:liquid_prism_example/features/components/demos/sheets_demo.dart';
import 'package:liquid_prism_example/features/components/demos/sidebar_demo.dart';
import 'package:liquid_prism_example/features/components/demos/sliders_demo.dart';
import 'package:liquid_prism_example/features/components/demos/stretch_demo.dart';
import 'package:liquid_prism_example/features/components/demos/surfaces_demo.dart';
import 'package:liquid_prism_example/features/components/demos/switches_demo.dart';
import 'package:liquid_prism_example/features/components/demos/tab_bar_demo.dart';
import 'package:liquid_prism_example/features/components/demos/text_fields_demo.dart';
import 'package:liquid_prism_example/features/components/demos/theming_demo.dart';
import 'package:liquid_prism_example/features/components/demos/tips_demo.dart';
import 'package:liquid_prism_example/features/components/demos/titles_demo.dart';
import 'package:liquid_prism_example/features/components/demos/toasts_demo.dart';
import 'package:liquid_prism_example/features/components/demos/toolbars_demo.dart';
import 'package:liquid_prism_example/features/components/demos/tooltips_demo.dart';
import 'package:liquid_prism_example/features/components/demos/transitions_demo.dart';
import 'package:liquid_prism_example/shared/search.dart';

/// The catalogue's sections.
enum ComponentGroup {
  /// Glass itself.
  materials('Materials'),

  /// Controls people touch.
  controls('Controls'),

  /// Typing and forms.
  input('Text Input'),

  /// Bars, tabs and pages.
  navigation('Navigation'),

  /// Menus, hints and badges.
  feedback('Menus and Feedback'),

  /// The device and building blocks.
  platform('Platform');

  new(this.title);

  /// The section title.
  final String title;
}

/// One page of the catalogue.
class ComponentEntry {
  /// Creates an entry.
  const new({
    required this.id,
    required this.title,
    required this.summary,
    required this.icon,
    required this.group,
    required this.symbols,
    required this.builder,
  });

  /// A stable identifier, used in keys and drivers.
  final String id;

  /// The page title.
  final String title;

  /// One line for the catalogue row and the page's introduction.
  final String summary;

  /// The catalogue row's symbol.
  final IconData icon;

  /// The section the entry is listed in.
  final ComponentGroup group;

  /// The public API the page demonstrates, for search and the page footer.
  final List<String> symbols;

  /// Builds the page.
  final WidgetBuilder builder;

  /// The tile color for [colors].
  Color color(PrismColors colors) => switch (group) {
    ComponentGroup.materials => colors.cyan,
    ComponentGroup.controls => colors.blue,
    ComponentGroup.input => colors.indigo,
    ComponentGroup.navigation => colors.purple,
    ComponentGroup.feedback => colors.orange,
    ComponentGroup.platform => colors.green,
  };

  int? _searchRank(String phrase, List<String> words) {
    final name = searchKey(title);
    final api = symbols.map(searchKey);
    if (name == phrase || api.contains(phrase)) return 0;
    if (name.startsWith(phrase) ||
        api.any((symbol) => symbol.startsWith(phrase))) {
      return 1;
    }
    if (words.every(name.contains) ||
        api.any((symbol) => words.every(symbol.contains))) {
      return 2;
    }
    final description = searchKey('$title $summary ${symbols.join(' ')}');
    return words.every(description.contains) ? 3 : null;
  }
}

/// Finds catalogue entries by title, API name and description, in that order.
List<ComponentEntry> searchCatalogue(String query) {
  final phrase = searchKey(query);
  if (phrase.isEmpty) return catalogue;
  final words = phrase.split(' ');
  final matches = [
    for (final (index, entry) in catalogue.indexed)
      if (entry._searchRank(phrase, words) case final rank?)
        (rank, index, entry),
  ]..sort((a, b) => a.$1 == b.$1 ? a.$2.compareTo(b.$2) : a.$1.compareTo(b.$1));
  return [for (final match in matches) match.$3];
}

/// Every page in the catalogue, in display order.
final catalogue = <ComponentEntry>[
  ComponentEntry(
    id: 'surfaces',
    title: 'Surfaces',
    summary: 'Glass in any shape, over anything.',
    icon: CupertinoIcons.square_stack_3d_up_fill,
    group: ComponentGroup.materials,
    symbols: ['PrismSurface', 'PrismGlass', 'PrismShape'],
    builder: (context) => const SurfacesDemo(),
  ),
  ComponentEntry(
    id: 'groups',
    title: 'Groups and Merging',
    summary: 'Nearby glass shares a pass and flows together.',
    icon: CupertinoIcons.drop_fill,
    group: ComponentGroup.materials,
    symbols: ['PrismGroup'],
    builder: (context) => const GroupsDemo(),
  ),
  ComponentEntry(
    id: 'transitions',
    title: 'Transitions',
    summary: 'Glass that materializes, or grows out of its neighbour.',
    icon: CupertinoIcons.sparkles,
    group: ComponentGroup.materials,
    symbols: [
      'PrismVisibility',
      'PrismTransition',
      'PrismTransitionStyle',
      'PrismPresence',
    ],
    builder: (context) => const TransitionsDemo(),
  ),
  ComponentEntry(
    id: 'stretch',
    title: 'Stretch',
    summary: 'Rubber-band physics for glass and everything else.',
    icon: CupertinoIcons.arrow_up_down,
    group: ComponentGroup.materials,
    symbols: [
      'PrismStretch',
      'PrismStretchPhysics',
      'PrismRubberBand',
      'PrismStretchAxes',
    ],
    builder: (context) => const StretchDemo(),
  ),
  ComponentEntry(
    id: 'lenses',
    title: 'Lenses',
    summary: 'The lifted lens of switches, sliders and tabs.',
    icon: CupertinoIcons.circle_lefthalf_fill,
    group: ComponentGroup.materials,
    symbols: ['PrismLensStyle', 'PrismOptics', 'PrismControlMotion'],
    builder: (context) => const LensesDemo(),
  ),
  ComponentEntry(
    id: 'buttons',
    title: 'Buttons',
    summary: 'Glass, prominent and flat actions with a tactile press.',
    icon: CupertinoIcons.hand_point_right_fill,
    group: ComponentGroup.controls,
    symbols: [
      'PrismButton',
      'PrismButtonStyle',
      'PrismButtonVariant',
      'PrismControlSize',
      'PrismLabelPlacement',
    ],
    builder: (context) => const ButtonsDemo(),
  ),
  ComponentEntry(
    id: 'switches',
    title: 'Switches',
    summary: 'A thumb that lifts into a lens as you toggle.',
    icon: CupertinoIcons.switch_camera_solid,
    group: ComponentGroup.controls,
    symbols: ['PrismSwitch', 'PrismSwitchStyle'],
    builder: (context) => const SwitchesDemo(),
  ),
  ComponentEntry(
    id: 'sliders',
    title: 'Sliders',
    summary: 'Continuous or stepped, with a knob that grows on hold.',
    icon: CupertinoIcons.slider_horizontal_3,
    group: ComponentGroup.controls,
    symbols: ['PrismSlider', 'PrismSliderStyle', 'PrismSliderTick'],
    builder: (context) => const SlidersDemo(),
  ),
  ComponentEntry(
    id: 'segmented',
    title: 'Segmented Controls',
    summary: 'A gliding selection, on a track or in glass.',
    icon: CupertinoIcons.rectangle_split_3x1_fill,
    group: ComponentGroup.controls,
    symbols: [
      'PrismSegmentedControl',
      'PrismSegmentedStyle',
      'PrismSegmentedVariant',
      'PrismSegmentedSizing',
    ],
    builder: (context) => const SegmentedDemo(),
  ),
  ComponentEntry(
    id: 'color-wells',
    title: 'Color Wells',
    summary: 'A swatch that opens the native color picker.',
    icon: CupertinoIcons.paintbrush_fill,
    group: ComponentGroup.controls,
    symbols: ['PrismColorWell', 'PrismColorWellStyle'],
    builder: (context) => const ColorWellsDemo(),
  ),
  ComponentEntry(
    id: 'haptics',
    title: 'Haptics',
    summary: 'Route every control’s feedback through your own policy.',
    icon: CupertinoIcons.waveform,
    group: ComponentGroup.controls,
    symbols: [
      'PrismHaptics',
      'PrismHapticEvent',
      'PrismHapticKind',
      'PrismHapticComponent',
    ],
    builder: (context) => const HapticsDemo(),
  ),
  ComponentEntry(
    id: 'text-fields',
    title: 'Text Fields',
    summary: 'A line, a secret or a few paragraphs.',
    icon: CupertinoIcons.textformat,
    group: ComponentGroup.input,
    symbols: ['PrismTextField', 'PrismTextFieldStyle'],
    builder: (context) => const TextFieldsDemo(),
  ),
  ComponentEntry(
    id: 'search',
    title: 'Search Fields',
    summary: 'Scopes, tokens, a toolbar button and your own suggestions.',
    icon: CupertinoIcons.search,
    group: ComponentGroup.input,
    symbols: [
      'PrismSearchField',
      'PrismSearchBar',
      'PrismSearchSuggestions',
      'PrismSearchStyle',
      'PrismSearchCancelVisibility',
      'PrismSearchScopes',
      'PrismSearchController',
      'PrismSearchToken',
    ],
    builder: (context) => const SearchDemo(),
  ),
  ComponentEntry(
    id: 'forms',
    title: 'Forms',
    summary: 'Grouped rows that check your work.',
    icon: CupertinoIcons.list_bullet_below_rectangle,
    group: ComponentGroup.input,
    symbols: [
      'PrismFormSection',
      'PrismFormRow',
      'PrismTextFormField',
      'PrismFormStyle',
    ],
    builder: (context) => const FormsDemo(),
  ),
  ComponentEntry(
    id: 'tab-bar',
    title: 'Tab Bar',
    summary: 'Floating navigation with a pill that follows your finger.',
    icon: CupertinoIcons.square_grid_2x2_fill,
    group: ComponentGroup.navigation,
    symbols: [
      'PrismTabBar',
      'PrismTab',
      'PrismTabRole',
      'PrismTabBarMinimizeBehavior',
      'PrismTabBarStyle',
      'PrismTabLabelBehavior',
      'PrismTabBarSizing',
    ],
    builder: (context) => const TabBarDemo(),
  ),
  ComponentEntry(
    id: 'sidebar',
    title: 'Sidebar',
    summary: 'Tabs in a glass sidebar on wide windows.',
    icon: CupertinoIcons.sidebar_left,
    group: ComponentGroup.navigation,
    symbols: ['PrismTabBarPlacement', 'PrismChromePlacement'],
    builder: (context) => const SidebarDemo(),
  ),
  ComponentEntry(
    id: 'toolbars',
    title: 'Toolbars',
    summary: 'Actions that share a capsule and come and go.',
    icon: CupertinoIcons.ellipsis_circle_fill,
    group: ComponentGroup.navigation,
    symbols: [
      'PrismToolbar',
      'PrismToolbarGroup',
      'PrismToolbarItem',
      'PrismToolbarSpacer',
      'PrismToolbarStyle',
      'PrismBackButton',
    ],
    builder: (context) => const ToolbarsDemo(),
  ),
  ComponentEntry(
    id: 'titles',
    title: 'Navigation Titles',
    summary: 'Large titles, inline titles and glass title capsules.',
    icon: CupertinoIcons.textformat_size,
    group: ComponentGroup.navigation,
    symbols: [
      'PrismTitle',
      'PrismTitleStyle',
      'PrismNavigationBarStyle',
      'PrismTitleDisplayMode',
    ],
    builder: (context) => const TitlesDemo(),
  ),
  ComponentEntry(
    id: 'pages',
    title: 'Page Layouts',
    summary: 'The scaffold: bars, headers, bottom bars and the lab.',
    icon: CupertinoIcons.rectangle_stack,
    group: ComponentGroup.navigation,
    symbols: [
      'PrismScaffold',
      'PrismSliverAppBar',
      'PrismScaffoldStyle',
      'PrismSliverEdgeToEdge',
    ],
    builder: (context) => const PagesDemo(),
  ),
  ComponentEntry(
    id: 'scroll-edges',
    title: 'Scroll Edges',
    summary: 'Content softens where it meets a bar.',
    icon: CupertinoIcons.rectangle_dock,
    group: ComponentGroup.navigation,
    symbols: [
      'PrismScrollEdge',
      'PrismScrollEdgeStyle',
      'PrismEdgeBlur',
      'PrismEdgeFade',
    ],
    builder: (context) => const ScrollEdgesDemo(),
  ),
  ComponentEntry(
    id: 'refresh',
    title: 'Pull to Refresh',
    summary: 'A drop that pinches off the Dynamic Island.',
    icon: CupertinoIcons.arrow_down_circle_fill,
    group: ComponentGroup.navigation,
    symbols: ['PrismRefreshController', 'onRefresh'],
    builder: (context) => const RefreshDemo(),
  ),
  ComponentEntry(
    id: 'sheets',
    title: 'Sheets',
    summary: 'Pages in sheets, and sheets that stretch.',
    icon: CupertinoIcons.rectangle_on_rectangle,
    group: ComponentGroup.navigation,
    symbols: ['PrismScaffold.sheet', 'PrismStretchPhysics.sheet'],
    builder: (context) => const SheetsDemo(),
  ),
  ComponentEntry(
    id: 'menus',
    title: 'Native Menus',
    summary: 'Real UIKit popups from glass triggers.',
    icon: CupertinoIcons.list_bullet,
    group: ComponentGroup.feedback,
    symbols: [
      'PrismMenu',
      'PrismMenuAction',
      'PrismSubmenu',
      'PrismMenuRegion',
      'PrismBackButton',
      'prismMenus',
    ],
    builder: (context) => const MenusDemo(),
  ),
  ComponentEntry(
    id: 'toasts',
    title: 'Toasts',
    summary:
        'Swipe toward the edge to dismiss a toast. Tap a card behind '
        'the front one to open the stack.',
    icon: CupertinoIcons.checkmark_circle_fill,
    group: ComponentGroup.feedback,
    symbols: [
      'PrismToast',
      'PrismToastController',
      'PrismToastHandle',
      'PrismToastLayout',
      'PrismToastSafeArea',
      'PrismToastStyle',
      'PrismToastHost',
    ],
    builder: (context) => const ToastsDemo(),
  ),
  ComponentEntry(
    id: 'tips',
    title: 'Tips',
    summary: 'Point out a feature, beside its control or in the page.',
    icon: CupertinoIcons.lightbulb_fill,
    group: ComponentGroup.feedback,
    symbols: [
      'PrismTip',
      'PrismTipAnchor',
      'PrismTipCard',
      'PrismTipSequence',
      'PrismTipStyle',
    ],
    builder: (context) => const TipsDemo(),
  ),
  ComponentEntry(
    id: 'tooltips',
    title: 'Tooltips',
    summary: 'A glass hint on hold or hover.',
    icon: CupertinoIcons.text_bubble_fill,
    group: ComponentGroup.feedback,
    symbols: ['PrismTooltip', 'PrismTooltipStyle'],
    builder: (context) => const TooltipsDemo(),
  ),
  ComponentEntry(
    id: 'badges',
    title: 'Badges',
    summary: 'Counts, labels and dots on tabs and actions.',
    icon: CupertinoIcons.app_badge_fill,
    group: ComponentGroup.feedback,
    symbols: ['PrismBadge'],
    builder: (context) => const BadgesDemo(),
  ),
  ComponentEntry(
    id: 'theming',
    title: 'Theming',
    summary: 'Shared defaults, local overrides.',
    icon: CupertinoIcons.paintbrush_fill,
    group: ComponentGroup.platform,
    symbols: ['PrismTheme', 'PrismThemeData', 'PrismColors'],
    builder: (context) => const ThemingDemo(),
  ),
  ComponentEntry(
    id: 'custom-controls',
    title: 'Custom Controls',
    summary: 'The press and selection behind every control.',
    icon: CupertinoIcons.hand_draw_fill,
    group: ComponentGroup.platform,
    symbols: ['PrismPressable', 'PrismSelection'],
    builder: (context) => const CustomControlsDemo(),
  ),
  ComponentEntry(
    id: 'platform',
    title: 'Device and Fold',
    summary: 'Version, size classes, bars and the hinge.',
    icon: CupertinoIcons.device_phone_portrait,
    group: ComponentGroup.platform,
    symbols: [
      'PrismPlatform',
      'PrismSystemChrome',
      'PrismSystemChromeData',
      'PrismFoldPosture',
    ],
    builder: (context) => const PlatformDemo(),
  ),
];
