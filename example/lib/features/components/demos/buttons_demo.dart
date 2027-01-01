import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Buttons: glass, flat and inset variants, sizes, icons, loading and disabled
/// states.
class ButtonsDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<ButtonsDemo> createState() => _ButtonsDemoState();
}

class _ButtonsDemoState extends State<ButtonsDemo> {
  var _taps = 0;
  var _favorite = false;
  var _bold = false;
  var _prominent = true;
  PrismControlSize _size = PrismControlSize.regular;
  PrismLabelPlacement _placement = PrismLabelPlacement.leading;
  var _destructive = false;
  var _enabled = true;

  Future<void> _save() =>
      Future<void>.delayed(const Duration(milliseconds: 1500));

  @override
  Widget build(BuildContext context) => DemoPage(
    id: 'buttons',
    wallpaper: 2,
    preview: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PrismGroup(
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Space.m,
            runSpacing: Space.m,
            children: [
              PrismButton(
                key: const ValueKey('buttons-preview'),
                label: 'Continue',
                icon: const Icon(CupertinoIcons.arrow_right_circle_fill),
                variant: _prominent
                    ? PrismButtonVariant.prominent
                    : PrismButtonVariant.regular,
                size: _size,
                role: _destructive ? PrismButtonRole.destructive : null,
                enabled: _enabled,
                style: PrismButtonStyle(labelPlacement: _placement),
                onPressed: () => setState(() => _taps++),
              ),
              PrismButton.icon(
                label: _favorite ? 'Remove favorite' : 'Add favorite',
                selected: _favorite,
                size: _size,
                enabled: _enabled,
                icon: Icon(
                  _favorite ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                ),
                onPressed: () => setState(() => _favorite = !_favorite),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.l),
        WallpaperCaption(
          _taps == 0
              ? 'Press and hold to feel the lift.'
              : '$_taps ${_taps == 1 ? 'tap' : 'taps'}',
        ),
      ],
    ),
    sections: [
      PrismFormSection(
        header: const Text('Variants'),
        children: [
          VariantRow(
            label: 'Glass',
            child: PrismButton(label: 'Share', onPressed: () {}),
          ),
          VariantRow(
            label: 'Prominent',
            child: PrismButton(
              label: 'Save',
              variant: PrismButtonVariant.prominent,
              onPressed: () {},
            ),
          ),
          VariantRow(
            label: 'Destructive',
            child: PrismButton(
              label: 'Delete',
              icon: const Icon(CupertinoIcons.trash),
              role: PrismButtonRole.destructive,
              onPressed: () {},
            ),
          ),
          VariantRow(
            label: 'Bordered',
            child: PrismButton(
              label: 'Add to list',
              variant: PrismButtonVariant.bordered,
              size: PrismControlSize.small,
              onPressed: () {},
            ),
          ),
          VariantRow(
            label: 'Borderless',
            child: PrismButton(
              label: 'Learn more',
              variant: PrismButtonVariant.borderless,
              size: PrismControlSize.small,
              onPressed: () {},
            ),
          ),
          VariantRow(
            label: 'Plain',
            child: PrismButton(
              label: 'Edit',
              icon: const Icon(CupertinoIcons.pencil),
              variant: PrismButtonVariant.plain,
              size: PrismControlSize.small,
              onPressed: () {},
            ),
          ),
          VariantRow(
            label: 'Inset',
            child: PrismSurface(
              shape: PrismShape.capsule,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PrismButton.icon(
                    label: 'Pause',
                    icon: const Icon(CupertinoIcons.pause_fill),
                    variant: PrismButtonVariant.inset,
                    size: PrismControlSize.regular,
                    onPressed: () {},
                  ),
                  PrismButton.icon(
                    label: 'Next',
                    icon: const Icon(CupertinoIcons.forward_fill),
                    variant: PrismButtonVariant.inset,
                    size: PrismControlSize.regular,
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
          VariantRow(
            label: 'Icon',
            child: PrismButton.icon(
              label: 'Compose',
              icon: const Icon(CupertinoIcons.square_pencil),
              onPressed: () {},
            ),
          ),
          VariantRow(
            label: 'Toggle',
            child: PrismButton.toggle(
              label: 'Bold',
              icon: const Icon(CupertinoIcons.bold),
              selected: _bold,
              onChanged: (value) => setState(() => _bold = value),
            ),
          ),
          VariantRow(
            label: 'Loading',
            child: PrismButton(
              label: 'Save draft',
              autoLoading: true,
              variant: PrismButtonVariant.prominent,
              onPressed: _save,
            ),
          ),
          const VariantRow(
            label: 'Disabled',
            child: PrismButton(label: 'Unavailable', onPressed: null),
          ),
        ],
      ),
      PrismFormSection(
        header: const Text('Sizes'),
        children: [
          VariantBlock(
            label: 'Mini to extra large',
            child: Wrap(
              spacing: Space.s,
              runSpacing: Space.s,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (final size in PrismControlSize.values)
                  PrismButton(label: size.name, size: size, onPressed: () {}),
              ],
            ),
          ),
        ],
      ),
      PrismFormSection(
        header: const Text('Options'),
        footer: const Text(
          'Every button keeps a 44-point hit area, whatever its size.',
        ),
        children: [
          SwitchRow(
            label: 'Prominent',
            value: _prominent,
            onChanged: (value) => setState(() => _prominent = value),
          ),
          SwitchRow(
            label: 'Destructive',
            value: _destructive,
            onChanged: (value) => setState(() => _destructive = value),
          ),
          SwitchRow(
            label: 'Enabled',
            value: _enabled,
            onChanged: (value) => setState(() => _enabled = value),
          ),
          ChoiceRow<PrismControlSize>(
            label: 'Size',
            value: _size,
            options: const {
              PrismControlSize.small: 'Small',
              PrismControlSize.regular: 'Regular',
              PrismControlSize.large: 'Large',
            },
            onChanged: (value) => setState(() => _size = value),
          ),
          ChoiceRow<PrismLabelPlacement>(
            label: 'Icon Placement',
            value: _placement,
            options: const {
              PrismLabelPlacement.leading: 'Leading',
              PrismLabelPlacement.trailing: 'Trailing',
              PrismLabelPlacement.above: 'Above',
            },
            onChanged: (value) => setState(() => _placement = value),
          ),
        ],
      ),
    ],
  );
}
