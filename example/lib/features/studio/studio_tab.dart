import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/app/app_scope.dart';
import 'package:liquid_prism_example/app/tab_page.dart';
import 'package:liquid_prism_example/data/wallpapers.dart';
import 'package:liquid_prism_example/features/studio/control_panel.dart';
import 'package:liquid_prism_example/features/studio/lens_canvas.dart';
import 'package:liquid_prism_example/features/studio/studio_model.dart';
import 'package:liquid_prism_example/shared/design.dart';

/// The Studio tab: a lens playground over the whole screen.
TabPage studioTab(BuildContext context) {
  final studio = AppScope.of(context).studio;
  return TabPage(
    title: 'Studio',
    largeTitle: false,
    scrollEdge: false,
    toolbar: [
      PrismToolbarGroup(
        items: [
          PrismToolbarItem.menu(
            key: const ValueKey('studio-wallpapers'),
            icon: const Icon(CupertinoIcons.photo),
            label: 'Wallpaper',
            menu: PrismMenu(
              title: 'Wallpaper',
              children: [
                for (final (index, wallpaper) in wallpapers.indexed)
                  PrismMenuAction<int>(
                    id: 'wallpaper-$index',
                    title: wallpaper.name,
                    value: index,
                    state: studio.wallpaper == index
                        ? PrismMenuElementState.on
                        : PrismMenuElementState.off,
                    onSelected: () => studio.wallpaper = index,
                  ),
              ],
            ),
          ),
          PrismToolbarItem.menu(
            key: const ValueKey('studio-presets'),
            icon: const Icon(CupertinoIcons.wand_stars),
            label: 'Presets',
            menu: PrismMenu(
              title: 'Presets',
              children: [
                for (final preset in lensPresets)
                  PrismMenuAction<String>(
                    id: 'preset-${preset.name}',
                    title: preset.name,
                    value: preset.name,
                    state: studio.optics == preset.optics
                        ? PrismMenuElementState.on
                        : PrismMenuElementState.off,
                    onSelected: () => studio.apply(preset),
                  ),
              ],
            ),
          ),
        ],
      ),
      PrismToolbarGroup(
        items: [
          PrismToolbarItem(
            key: const ValueKey('studio-reset-bar'),
            icon: const Icon(CupertinoIcons.arrow_counterclockwise),
            label: 'Reset lens',
            onPressed: studio.reset,
          ),
        ],
      ),
    ],
    body: StudioPage(studio: studio),
  );
}

/// The canvas filling the body, with the control panel floating over it:
/// along the bottom on a phone, beside the canvas on a wide window.
class StudioPage extends StatelessWidget {
  /// Creates the page.
  const new({super.key, required this.studio});

  /// The lens and wallpaper state.
  final StudioModel studio;

  /// Windows at least this wide put the panel at the side.
  static const double sidePanelBreakpoint = 700;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: studio,
    builder: (context, _) {
      final insets = MediaQuery.paddingOf(context);
      return LayoutBuilder(
        builder: (context, constraints) {
          final side = constraints.maxWidth >= sidePanelBreakpoint;
          final available = constraints.maxHeight - insets.vertical;
          final panel = ControlPanel(
            studio: studio,
            maxHeight: side ? available - Space.l : available * .55,
          );
          return Stack(
            children: [
              Positioned.fill(child: LensCanvas(studio: studio)),
              if (side)
                PositionedDirectional(
                  top: insets.top,
                  end: insets.right + Space.l,
                  width: 340,
                  child: panel,
                )
              else
                Positioned(
                  left: insets.left + Space.s,
                  right: insets.right + Space.s,
                  bottom: insets.bottom + Space.s,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 520),
                      child: panel,
                    ),
                  ),
                ),
            ],
          );
        },
      );
    },
  );
}
