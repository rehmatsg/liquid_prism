import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

import 'package:liquid_prism_example/data/wallpapers.dart';
import 'package:liquid_prism_example/features/studio/studio_model.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';

/// The Studio's glass controls: a compact dock with the wallpapers, which
/// expands into every lens and optical setting.
class ControlPanel extends StatelessWidget {
  /// Creates the panel for [studio].
  const new({super.key, required this.studio, this.maxHeight = 520});

  /// The lens and wallpaper state.
  final StudioModel studio;

  /// The tallest the expanded panel may grow.
  final double maxHeight;

  /// The key of the panel's glass.
  static const ValueKey<String> panelKey = ValueKey('studio-panel');

  /// The key of the expand and collapse button.
  static const ValueKey<String> toggleKey = ValueKey('studio-panel-toggle');

  @override
  Widget build(BuildContext context) {
    final expanded = studio.expanded;
    return PrismSurface(
      key: panelKey,
      shape: PrismShape.rect(cornerRadius: expanded ? 30 : 32),
      child: AnimatedSize(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        alignment: Alignment.bottomCenter,
        child: expanded
            ? ConstrainedBox(
                constraints: BoxConstraints(maxHeight: maxHeight),
                child: _Expanded(studio: studio),
              )
            : _Dock(studio: studio),
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const new({required this.studio});

  final StudioModel studio;

  @override
  Widget build(BuildContext context) => PrismButton.icon(
    key: ControlPanel.toggleKey,
    label: studio.expanded ? 'Hide lens settings' : 'Show lens settings',
    icon: Icon(
      studio.expanded
          ? CupertinoIcons.chevron_down
          : CupertinoIcons.slider_horizontal_3,
    ),
    style: const PrismButtonStyle(minimumSize: Size.square(40)),
    onPressed: () => studio.expanded = !studio.expanded,
  );
}

class _Dock extends StatelessWidget {
  const new({required this.studio});

  final StudioModel studio;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(Space.xs + 2),
    child: Row(
      children: [
        _Toggle(studio: studio),
        const SizedBox(width: Space.xs),
        Expanded(child: _WallpaperStrip(studio: studio, swatch: 36)),
      ],
    ),
  );
}

class _Expanded extends StatelessWidget {
  const new({required this.studio});

  final StudioModel studio;

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final optics = studio.optics;
    void set(PrismOptics value) => studio.optics = value;
    String points(double value) => '${value.round()} pt';
    String fixed(double value) => value.toStringAsFixed(2);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(Space.page, Space.s, Space.s, 0),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    'Lens',
                    style: AppText.headline.copyWith(color: colors.label),
                  ),
                ),
              ),
              PrismButton(
                key: const ValueKey('studio-reset'),
                label: 'Reset',
                size: PrismControlSize.small,
                onPressed: studio.reset,
              ),
              const SizedBox(width: Space.s),
              _Toggle(studio: studio),
            ],
          ),
        ),
        Flexible(
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: Space.m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Presets(studio: studio),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: Space.page),
                  child: _WallpaperStrip(studio: studio, swatch: 44),
                ),
                ChoiceRow<LensShape>(
                  label: 'Shape',
                  value: studio.shape,
                  options: const {
                    LensShape.circle: 'Circle',
                    LensShape.squircle: 'Rounded',
                    LensShape.capsule: 'Capsule',
                  },
                  onChanged: (value) => studio.shape = value,
                ),
                SliderRow(
                  key: const ValueKey('studio-size'),
                  label: 'Size',
                  value: studio.size,
                  min: StudioModel.minSize,
                  max: StudioModel.maxSize,
                  format: points,
                  onChanged: (value) => studio.size = value,
                ),
                SliderRow(
                  label: 'Rim Width',
                  value: optics.edgeWidth,
                  min: 1,
                  max: 64,
                  format: points,
                  onChanged: (value) => set(optics.copyWith(edgeWidth: value)),
                ),
                SliderRow(
                  key: const ValueKey('studio-refraction'),
                  label: 'Refraction',
                  value: optics.refraction,
                  max: 64,
                  format: points,
                  onChanged: (value) => set(optics.copyWith(refraction: value)),
                ),
                SliderRow(
                  label: 'Dispersion',
                  value: optics.dispersion,
                  max: 3,
                  format: fixed,
                  onChanged: (value) => set(optics.copyWith(dispersion: value)),
                ),
                SliderRow(
                  label: 'Frost',
                  value: optics.frost,
                  max: 12,
                  format: (value) => value.toStringAsFixed(1),
                  onChanged: (value) => set(optics.copyWith(frost: value)),
                ),
                SliderRow(
                  label: 'Light',
                  value: optics.light,
                  max: 2,
                  format: fixed,
                  onChanged: (value) => set(optics.copyWith(light: value)),
                ),
                SliderRow(
                  label: 'Reflection',
                  value: optics.reflection,
                  max: 2,
                  format: fixed,
                  onChanged: (value) => set(optics.copyWith(reflection: value)),
                ),
                SliderRow(
                  label: 'Reflection Reach',
                  value: optics.reflectionReach,
                  max: 80,
                  format: points,
                  onChanged: (value) =>
                      set(optics.copyWith(reflectionReach: value)),
                ),
                SliderRow(
                  label: 'Splay',
                  value: optics.splay,
                  format: fixed,
                  onChanged: (value) => set(optics.copyWith(splay: value)),
                ),
                SliderRow(
                  label: 'Brightness',
                  value: optics.brightness,
                  min: -.5,
                  max: .5,
                  format: fixed,
                  onChanged: (value) => set(optics.copyWith(brightness: value)),
                ),
                SliderRow(
                  label: 'Saturation',
                  value: optics.saturation,
                  max: 2,
                  format: fixed,
                  onChanged: (value) => set(optics.copyWith(saturation: value)),
                ),
                SliderRow(
                  label: 'Tint',
                  value: optics.tint.a,
                  max: .5,
                  format: (value) => '${(value * 100).round()}%',
                  onChanged: (value) => set(
                    optics.copyWith(
                      tint: const Color(0xFFFFFFFF).withValues(alpha: value),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Presets extends StatelessWidget {
  const new({required this.studio});

  final StudioModel studio;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: Space.tap + Space.m * 2,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: Space.page,
        vertical: Space.m,
      ),
      itemCount: lensPresets.length,
      separatorBuilder: (context, index) => const SizedBox(width: Space.s),
      itemBuilder: (context, index) {
        final preset = lensPresets[index];
        final active =
            studio.optics == preset.optics && studio.shape == preset.shape;
        return PrismButton(
          key: ValueKey('studio-preset-${preset.name}'),
          label: preset.name,
          size: PrismControlSize.small,
          selected: active,
          variant: active ? PrismButtonVariant.prominent : null,
          onPressed: () => studio.apply(preset),
        );
      },
    ),
  );
}

class _WallpaperStrip extends StatelessWidget {
  const new({required this.studio, required this.swatch});

  final StudioModel studio;
  final double swatch;

  @override
  Widget build(BuildContext context) {
    final tint = PrismTheme.tintOf(context);
    return SizedBox(
      height: Space.tap,
      child: ListView.separated(
        key: PageStorageKey('studio-wallpapers-$swatch'),
        scrollDirection: Axis.horizontal,
        itemCount: wallpapers.length,
        separatorBuilder: (context, index) => const SizedBox(width: Space.xs),
        itemBuilder: (context, index) {
          final selected = studio.wallpaper == index;
          return PrismPressable(
            key: ValueKey('studio-wallpaper-$index'),
            label: 'Use the ${wallpapers[index].name} wallpaper',
            selected: selected,
            onPressed: () => studio.wallpaper = index,
            child: SizedBox(
              width: Space.tap,
              height: Space.tap,
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: swatch.clamp(0, Space.tap - 6),
                  height: swatch.clamp(0, Space.tap - 6),
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: selected ? tint : tint.withValues(alpha: 0),
                      width: 2,
                    ),
                  ),
                  child: ClipOval(
                    child: Image(
                      image: ResizeImage(
                        wallpapers[index].image,
                        width: 120,
                        policy: ResizeImagePolicy.fit,
                      ),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
