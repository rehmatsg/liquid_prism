import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/app/app_scope.dart';
import 'package:liquid_prism_example/app/tab_page.dart';
import 'package:liquid_prism_example/data/wallpapers.dart';
import 'package:liquid_prism_example/features/studio/control_panel.dart';
import 'package:liquid_prism_example/features/studio/lens_canvas.dart';
import 'package:liquid_prism_example/features/studio/playgrounds.dart';
import 'package:liquid_prism_example/features/studio/studio_model.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/fold_layout.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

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
          if (studio.mode == StudioMode.lens)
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
      if (studio.mode == StudioMode.lens)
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
          final size = constraints.biggest;
          final pane = showcasePane(context, size, insets, trailingOnTie: true);
          final fold = showcaseFold(context, Axis.horizontal);
          final side = pane.width >= sidePanelBreakpoint;
          final bottomPane = fold != null && pane.bottom - fold.bottom >= 100;
          final dockTop = bottomPane && fold.bottom > pane.top
              ? fold.bottom
              : pane.top;
          final available = pane.bottom - dockTop;
          final dockWidth = side ? 340.0 : 520.0;
          final selectorTop = pane.top + Space.s;
          final stageTop = selectorTop + Space.tap + Space.l;
          final stageBottom = bottomPane && fold.top > stageTop
              ? fold.top
              : pane.bottom;

          return Stack(
            children: [
              Positioned.fill(
                child: studio.mode == StudioMode.lens
                    ? LensCanvas(studio: studio)
                    : WallpaperView(wallpaper: wallpapers[studio.wallpaper]),
              ),
              if (studio.mode == StudioMode.lens)
                Positioned(
                  left: pane.left + Space.s,
                  right: size.width - pane.right + Space.s,
                  bottom: size.height - pane.bottom + Space.s,
                  child: Align(
                    alignment: side
                        ? AlignmentDirectional.centerEnd
                        : Alignment.center,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: dockWidth),
                      child: ControlPanel(
                        studio: studio,
                        maxHeight: side
                            ? available - Space.l
                            : available * (bottomPane ? .90 : .60),
                      ),
                    ),
                  ),
                )
              else
                Positioned(
                  left: pane.left + Space.s,
                  right: size.width - pane.right + Space.s,
                  top: stageTop,
                  bottom: size.height - pane.bottom + Space.s,
                  child: StudioPlayground(
                    key: ValueKey(studio.mode),
                    mode: studio.mode,
                    previewHeight: bottomPane ? stageBottom - stageTop : null,
                    controlsTop: bottomPane ? dockTop - stageTop : null,
                  ),
                ),
              Positioned(
                left: pane.left + Space.s,
                right: size.width - pane.right + Space.s,
                top: selectorTop,
                child: Center(
                  child: PrismSegmentedControl<StudioMode>(
                    label: 'Studio playground',
                    selectedValue: studio.mode,
                    onValueChanged: (mode) => studio.mode = mode,
                    style: const PrismSegmentedStyle(
                      variant: PrismSegmentedVariant.glass,
                      sizing: PrismSegmentedSizing.fitLabels,
                    ),
                    children: const {
                      StudioMode.lens: Text('Lens'),
                      StudioMode.motion: Text('Motion'),
                      StudioMode.merge: Text('Merge'),
                    },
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
