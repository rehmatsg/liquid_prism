import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Custom controls: the press and selection treatments behind the package's
/// own controls, for controls of your own.
class CustomControlsDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<CustomControlsDemo> createState() => _CustomControlsDemoState();
}

class _CustomControlsDemoState extends State<CustomControlsDemo> {
  int _rating = 3;
  int _presses = 0;
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    return DemoPage(
      id: 'custom-controls',
      preview: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var star = 1; star <= 5; star++)
                PrismPressable(
                  key: ValueKey('custom-star-$star'),
                  label: '$star ${star == 1 ? 'star' : 'stars'}',
                  selected: star <= _rating,
                  onPressed: () => setState(() => _rating = star),
                  child: SizedBox.square(
                    dimension: Space.tap,
                    child: Icon(
                      star <= _rating
                          ? CupertinoIcons.star_fill
                          : CupertinoIcons.star,
                      size: 30,
                      color: onWallpaper,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: Space.l),
          const WallpaperCaption('A rating built on PrismPressable.'),
        ],
      ),
      sections: [
        PrismFormSection(
          header: const Text('PrismPressable'),
          footer: const Text(
            'Spring press feedback with velocity, plus button semantics, '
            'focus and keyboard activation. The glass constructor hands '
            'the stretch to glass inside it.',
          ),
          children: [
            VariantRow(
              label: 'Glass press',
              child: PrismPressable.glass(
                label: 'Pressed $_presses times',
                onPressed: () => setState(() => _presses++),
                child: PrismSurface(
                  shape: PrismShape.capsule,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: Space.l,
                      vertical: Space.s + 2,
                    ),
                    child: Text(
                      '$_presses',
                      style: AppText.headline.copyWith(color: colors.label),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        PrismFormSection(
          header: const Text('PrismSelection'),
          footer: const Text(
            'The selected fill the tab bar and segmented controls rest on.',
          ),
          children: [
            Padding(
              padding: const EdgeInsets.all(Space.l),
              child: Wrap(
                spacing: Space.s,
                children: [
                  for (final filter in const ['All', 'Photos', 'Videos'])
                    PrismPressable(
                      label: filter,
                      selected: _filter == filter,
                      onPressed: () => setState(() => _filter = filter),
                      child: PrismSelection(
                        selected: _filter == filter,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: Space.l,
                            vertical: Space.s + 2,
                          ),
                          child: Text(
                            filter,
                            style: AppText.subheadline.copyWith(
                              color: colors.label,
                              fontWeight: _filter == filter
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
