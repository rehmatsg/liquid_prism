import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/physics.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

import 'package:liquid_prism_example/data/wallpapers.dart';
import 'package:liquid_prism_example/features/studio/studio_model.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';

/// The Studio's glass controls: a compact dock with the wallpapers, which
/// expands into every lens and optical setting.
class ControlPanel extends StatefulWidget {
  /// Creates the panel for [studio].
  const new({super.key, required this.studio, required this.maxHeight});

  /// The lens and wallpaper state.
  final StudioModel studio;

  /// The tallest the expanded panel may grow.
  final double maxHeight;

  /// The key of the panel's glass.
  static const ValueKey<String> panelKey = ValueKey('studio-panel');

  /// The key of the expand and collapse button.
  static const ValueKey<String> toggleKey = ValueKey('studio-panel-toggle');

  @override
  State<ControlPanel> createState() => _ControlPanelState();
}

class _ControlPanelState extends State<ControlPanel>
    with SingleTickerProviderStateMixin {
  static const double _dockHeight = Space.tap + Space.m;
  static final SpringDescription _spring = const PrismSpring(
    response: Duration(milliseconds: 290),
    bounce: 0,
  ).description;

  late final _reveal = AnimationController.unbounded(
    vsync: this,
    value: widget.studio.expanded ? 1 : 0,
  );
  double? _target;

  void _sync() {
    final target = widget.studio.expanded ? 1.0 : 0.0;
    if (MediaQuery.disableAnimationsOf(context)) {
      _target = target;
      _reveal.value = target;
    } else if (_target != target) {
      _target = target;
      if (_reveal.value == target && !_reveal.isAnimating) return;
      _reveal.animateWith(
        SpringSimulation(
          _spring,
          _reveal.value,
          target,
          _reveal.velocity,
          snapToEnd: true,
        ),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(ControlPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final studio = widget.studio;
    final settingsHeight = (widget.maxHeight - _dockHeight).clamp(
      0.0,
      double.infinity,
    );
    return PrismSurface(
      key: ControlPanel.panelKey,
      shape: const PrismShape.rect(cornerRadius: Corner.panel),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AnimatedBuilder(
            animation: _reveal,
            child: _Expanded(studio: studio),
            builder: (context, child) {
              final progress = _reveal.value.clamp(0.0, 1.0);
              final hidden = progress == 0 || settingsHeight == 0;
              return Offstage(
                offstage: hidden,
                child: ExcludeFocus(
                  excluding: !studio.expanded,
                  child: IgnorePointer(
                    ignoring: !studio.expanded,
                    child: ExcludeSemantics(
                      excluding: !studio.expanded,
                      child: ClipRect(
                        child: Align(
                          alignment: Alignment.topCenter,
                          heightFactor: hidden ? 0 : progress,
                          child: SizedBox(
                            height: settingsHeight,
                            child: PrismPresence(
                              progress: _reveal,
                              contentBlur: 0,
                              materialize: false,
                              child: child!,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.all(6),
            child: Row(
              children: [
                PrismButton.icon(
                  key: ControlPanel.toggleKey,
                  label: studio.expanded
                      ? 'Hide lens settings'
                      : 'Show lens settings',
                  icon: AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 140),
                    child: Icon(
                      studio.expanded
                          ? CupertinoIcons.chevron_down
                          : CupertinoIcons.slider_horizontal_3,
                      key: ValueKey(studio.expanded),
                    ),
                  ),
                  style: const PrismButtonStyle(
                    minimumSize: Size.square(Space.tap),
                    maximumSize: Size.square(Space.tap),
                    padding: EdgeInsets.zero,
                    iconSize: 18,
                  ),
                  onPressed: () => studio.expanded = !studio.expanded,
                ),
                const SizedBox(width: Space.s),
                Expanded(child: _WallpaperStrip(studio: studio)),
              ],
            ),
          ),
        ],
      ),
    );
  }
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
    return SingleChildScrollView(
      key: const PageStorageKey('studio-lens-settings'),
      padding: const EdgeInsets.only(bottom: Space.m),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.page,
              Space.m,
              Space.page,
              0,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Opacity(
                      opacity: PrismPresence.of(context),
                      child: Text(
                        'Lens Settings',
                        style: AppText.title3.copyWith(color: colors.label),
                      ),
                    ),
                  ),
                ),
                PrismButton(
                  key: const ValueKey('studio-reset'),
                  label: 'Reset',
                  size: PrismControlSize.small,
                  onPressed: studio.reset,
                ),
              ],
            ),
          ),
          _Presets(studio: studio),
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
            onChanged: (value) => set(optics.copyWith(reflectionReach: value)),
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
          style: active
              ? null
              : PrismButtonStyle(
                  foregroundColor: PrismColors.of(context).label,
                ),
          onPressed: () => studio.apply(preset),
        );
      },
    ),
  );
}

class _WallpaperStrip extends StatelessWidget {
  const new({required this.studio});

  final StudioModel studio;

  @override
  Widget build(BuildContext context) {
    final tint = PrismTheme.tintOf(context);
    return SizedBox(
      height: Space.tap,
      child: ListView.separated(
        key: const PageStorageKey('studio-wallpapers'),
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
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 150),
                  width: 36,
                  height: 36,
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
