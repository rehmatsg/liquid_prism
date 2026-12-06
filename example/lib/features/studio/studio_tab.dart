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
import 'package:liquid_prism_example/shared/page_layout.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// The Studio tab: a lens playground over the whole screen.
TabPage studioTab(BuildContext context) {
  final studio = AppScope.of(context).studio;
  return TabPage(
    title: PrismSegmentedControl<StudioMode>(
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
    largeTitle: false,
    scrollEdge: false,
    toolbar: [
      PrismToolbarGroup(
        items: [
          PrismToolbarItem.menu(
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
        ],
      ),
    ],
    body: StudioPage(studio: studio),
  );
}

/// The full-bleed canvas and the controls anchored within its safe pane.
class StudioPage extends StatelessWidget {
  /// Creates the page.
  const new({super.key, required this.studio});

  /// The lens and wallpaper state.
  final StudioModel studio;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: studio,
    builder: (context, _) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final layout = PageLayout.of(context, size);
          final pane = layout.pane;
          final fold = layout.horizontalHinge;
          final bottomPane = fold != null && pane.bottom - fold.bottom >= 100;
          final dockTop = bottomPane && fold.bottom > pane.top
              ? fold.bottom
              : pane.top;
          final stageTop = pane.top + Space.s;
          final stageBottom = bottomPane && fold.top > stageTop
              ? fold.top
              : pane.bottom;
          final lensMode = studio.mode == StudioMode.lens;

          return Stack(
            children: [
              Positioned.fill(
                child: lensMode
                    ? LensCanvas(studio: studio, pane: pane)
                    : WallpaperView(wallpaper: wallpapers[studio.wallpaper]),
              ),
              Positioned(
                left: pane.left + Space.floating,
                right: size.width - pane.right + Space.floating,
                top: lensMode ? null : stageTop,
                bottom: size.height - pane.bottom + Space.floating,
                child: MediaQuery.removePadding(
                  context: context,
                  removeLeft: true,
                  removeTop: true,
                  removeRight: true,
                  removeBottom: true,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: Space.panel),
                      child: lensMode
                          ? ControlPanel(
                              studio: studio,
                              maxHeight:
                                  (pane.bottom - dockTop) *
                                  (bottomPane ? .90 : .60),
                            )
                          : StudioPlayground(
                              key: ValueKey(studio.mode),
                              mode: studio.mode,
                              previewHeight: bottomPane
                                  ? stageBottom - stageTop
                                  : null,
                              controlsTop: bottomPane
                                  ? dockTop - stageTop
                                  : null,
                            ),
                    ),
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
