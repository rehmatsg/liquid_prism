import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Native menus: from a button, a toolbar item, a long press and code.
class MenusDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<MenusDemo> createState() => _MenusDemoState();
}

class _MenusDemoState extends State<MenusDemo> {
  String _result = 'Choose something to see what comes back.';
  bool _favorite = false;
  String _sort = 'Date';
  int _ideas = 0;

  void _selected(Object? value) {
    if (mounted && value != null) setState(() => _result = 'Chose $value');
  }

  PrismMenu _menu() => PrismMenu(
    children: [
      PrismMenuAction<String>(
        id: 'menu-favorite',
        title: _favorite ? 'Remove Favorite' : 'Add to Favorites',
        value: 'Favorite',
        icon: const PrismMenuSfSymbol('heart'),
        state: _favorite ? PrismMenuElementState.on : PrismMenuElementState.off,
        onSelected: () => setState(() => _favorite = !_favorite),
      ),
      PrismMenuAction<String>(
        id: 'menu-idea',
        title: 'New Idea',
        subtitle: '$_ideas so far',
        value: 'New Idea',
        icon: const PrismMenuSfSymbol('sparkles'),
        onSelected: () => setState(() => _ideas++),
      ),
      const PrismMenuDivider(),
      PrismSubmenu(
        title: 'Sort By',
        subtitle: _sort,
        icon: const PrismMenuSfSymbol('arrow.up.arrow.down'),
        singleSelection: true,
        children: [
          for (final sort in const ['Date', 'Name', 'Size'])
            PrismMenuAction<String>(
              id: 'menu-sort-$sort',
              title: sort,
              value: 'Sort by $sort',
              state: _sort == sort
                  ? PrismMenuElementState.on
                  : PrismMenuElementState.off,
              onSelected: () => setState(() => _sort = sort),
            ),
        ],
      ),
      PrismMenuSection(
        title: 'Loaded when opened',
        children: [
          PrismMenuDeferred(
            id: 'menu-deferred',
            loader: () async => [
              PrismMenuAction<String>(
                id: 'menu-count',
                title: '$_ideas ideas so far',
                value: 'Idea count',
                icon: const PrismMenuSfSymbol('lightbulb'),
              ),
            ],
          ),
        ],
      ),
      const PrismMenuAction<String>(
        id: 'menu-unavailable',
        title: 'Coming Soon',
        enabled: false,
        icon: PrismMenuSfSymbol('clock'),
      ),
      const PrismMenuDivider(),
      PrismMenuAction<String>(
        id: 'menu-reset',
        title: 'Reset',
        value: 'Reset',
        destructive: true,
        icon: const PrismMenuSfSymbol('arrow.counterclockwise'),
        onSelected: () => setState(() {
          _favorite = false;
          _ideas = 0;
          _sort = 'Date';
        }),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => DemoPage(
    id: 'menus',
    wallpaper: 7,
    preview: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PrismButton.menu(
          key: const ValueKey('menus-button'),
          label: 'Actions',
          icon: const Icon(CupertinoIcons.ellipsis_circle),
          trailingIcon: const Icon(CupertinoIcons.chevron_down),
          variant: PrismButtonVariant.prominent,
          menu: _menu(),
          onSelected: _selected,
        ),
        const SizedBox(height: Space.l),
        WallpaperCaption(_result),
      ],
    ),
    sections: [
      PrismFormSection(
        header: const Text('Triggers'),
        footer: const Text(
          'On iOS, UIKit presents the popup; elsewhere a Flutter menu '
          'stands in. Customize the model, not the renderer. Hold the back '
          'button on an opened page to jump back through the pages.',
        ),
        children: [
          VariantRow(
            label: 'Toolbar item',
            child: PrismToolbar.group(
              items: [
                PrismToolbarItem.menu(
                  icon: const Icon(CupertinoIcons.ellipsis),
                  label: 'Toolbar menu',
                  menu: _menu(),
                  onSelected: _selected,
                ),
              ],
            ),
          ),
          VariantRow(
            label: 'Primary action',
            child: PrismButton.menu(
              key: const ValueKey('menus-primary'),
              label: 'New Idea',
              icon: const Icon(CupertinoIcons.lightbulb),
              menu: _menu(),
              primaryAction: () {
                setState(() => _ideas++);
                _selected('New Idea');
              },
              onSelected: _selected,
            ),
          ),
          VariantRow(
            label: 'Back button',
            child: PrismButton(
              key: const ValueKey('menus-history'),
              label: 'Open Pages',
              onPressed: () => _HistoryPage.open(context, 1),
            ),
          ),
          VariantRow(
            label: 'From code',
            child: Builder(
              builder: (context) => PrismButton(
                label: 'Show',
                onPressed: () async {
                  final value = await prismMenus.show<String>(
                    context: context,
                    menu: _menu(),
                  );
                  _selected(value);
                },
              ),
            ),
          ),
          VariantBlock(
            label: 'Long press',
            child: PrismMenuRegion(
              key: const ValueKey('menus-region'),
              trigger: PrismMenuTrigger.longPress,
              anchor: PrismMenuAnchorMode.tapPoint,
              menu: _menu(),
              onSelected: _selected,
              child: Container(
                height: 72,
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  color: PrismColors.of(context).tertiarySystemFill,
                  shape: RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      CupertinoIcons.hand_draw,
                      color: PrismColors.of(context).secondaryLabel,
                    ),
                    const SizedBox(width: Space.s),
                    Flexible(
                      child: Text(
                        'Hold here',
                        overflow: TextOverflow.ellipsis,
                        style: AppText.body.copyWith(
                          color: PrismColors.of(context).secondaryLabel,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ],
  );
}

class _HistoryPage extends StatelessWidget {
  const new({required this.depth});

  final int depth;

  static void open(BuildContext context, int depth) => Navigator.of(
    context,
  ).push<void>(CupertinoPageRoute(builder: (_) => _HistoryPage(depth: depth)));

  @override
  Widget build(BuildContext context) => PrismScaffold(
    backgroundColor: PrismColors.of(context).systemGroupedBackground,
    title: Text('Page $depth'),
    historyTitle: 'Page $depth',
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrismButton(
            label: 'Go Deeper',
            onPressed: () => open(context, depth + 1),
          ),
          const SizedBox(height: Space.l),
          Text(
            'Hold the back button to jump back.',
            style: AppText.body.copyWith(
              color: PrismColors.of(context).secondaryLabel,
            ),
          ),
        ],
      ),
    ),
  );
}
