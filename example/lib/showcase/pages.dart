import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

import 'package:liquid_prism_example/showcase/model.dart';
import 'package:liquid_prism_example/showcase/previews.dart';
import 'package:liquid_prism_example/showcase/refresh_page.dart';
import 'package:liquid_prism_example/showcase/widgets.dart';

/// The showcase landing page with featured component demos.
class ExplorePage extends StatelessWidget {
  /// Creates an [ExplorePage].
  const new({
    super.key,
    required this.model,
    required this.open,
    required this.onStudio,
    this.controller,
  });

  /// Shared showcase appearance and interaction state.
  final ShowcaseModel model;

  /// Called to open the selected component demonstration.
  final ValueChanged<ComponentInfo> open;

  /// Called to open the optics studio.
  final VoidCallback onStudio;

  /// The optional controller for the page scroll view.
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) => LargeTitlePage(
    title: 'Explore',
    subtitle: 'Liquid glass for Flutter, made to feel native.',
    controller: controller,
    children: [
      ExploreHero(model: model, onStudio: onStudio),
      const SizedBox(height: 32),
      InsetSection(
        header: 'Try it',
        children: [
          ListRow(
            title: 'A brighter idea',
            icon: CupertinoIcons.lightbulb_fill,
            iconColor: PrismColors.of(context).yellow,
            trailing: PrismSwitch(
              label: 'A brighter idea',
              value: model.enabled,
              onChanged: (v) => model.change(() => model.enabled = v),
            ),
          ),
          SliderRow(
            title: 'Intensity',
            value: model.level,
            display: '${(model.level * 100).round()}%',
            onChanged: (v) => model.change(() => model.level = v),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                PrismButton(
                  label: 'Try a button',
                  variant: PrismButtonVariant.prominent,
                  onPressed: () => model.change(() => model.taps++),
                  child: const Text('Try a button'),
                ),
                FavoriteButton(model: model),
                Text(
                  model.taps == 0
                      ? 'Hold to feel the lift.'
                      : '${model.taps} ${model.taps == 1 ? 'tap' : 'taps'}',
                  style: TextStyle(fontSize: 15, color: muted(context)),
                ),
              ],
            ),
          ),
        ],
      ),
      InsetSection(
        header: 'Featured',
        children: [
          for (final info in [
            components[0],
            components[1],
            components[6],
            components[8],
          ])
            ComponentRow(info: info, onPressed: () => open(info)),
          ListRow(
            key: const ValueKey('open-refresh'),
            title: 'Pull to refresh',
            subtitle: 'Pull this page down, or open an inbox',
            icon: CupertinoIcons.arrow_down_circle_fill,
            iconColor: PrismColors.of(context).indigo,
            onPressed: () => Navigator.of(context).push<void>(
              CupertinoPageRoute(builder: (_) => const RefreshFeedPage()),
            ),
          ),
        ],
      ),
    ],
  );
}

/// The artwork banner linking to the optics studio.
class ExploreHero extends StatelessWidget {
  /// Creates an [ExploreHero].
  const new({super.key, required this.model, required this.onStudio});

  /// Shared showcase appearance and interaction state.
  final ShowcaseModel model;

  /// Called to open the optics studio.
  final VoidCallback onStudio;

  @override
  Widget build(BuildContext context) => ArtCanvas(
    variant: model.wallpaper,
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          Art.names[model.wallpaper].toUpperCase(),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 28),
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 240),
            child: PrismSurface(
              key: const ValueKey('hero-glass'),
              shape: const PrismShape.rect(cornerRadius: 28),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 22,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      CupertinoIcons.sparkles,
                      size: 30,
                      color: PrismColors.light.label,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Hello, glass.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: PrismColors.light.label,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'A fresh perspective.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15,
                        color: PrismColors.light.secondaryLabel,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 28),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 14,
          children: [
            const Text(
              'Real refraction,\nright on the artwork.',
              style: TextStyle(fontSize: 15, height: 1.3),
            ),
            PrismButton(
              label: 'Make it yours',
              variant: PrismButtonVariant.prominent,
              onPressed: onStudio,
              child: const Text('Make it yours'),
            ),
          ],
        ),
      ],
    ),
  );
}

/// Controls for customizing showcase appearance and optics.
class StudioPage extends StatelessWidget {
  /// Creates a [StudioPage].
  const new({super.key, required this.model, this.controller});

  /// Shared showcase appearance and interaction state.
  final ShowcaseModel model;

  /// The optional controller for the page scroll view.
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    return LargeTitlePage(
      title: 'Studio',
      subtitle: 'Shape the glass. Every screen follows.',
      controller: controller,
      children: [
        LensPlayground(
          model: model,
          expert: model.previewOptics || model.globalOptics,
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          child: Text(
            'Drag the glass across the artwork.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: colors.secondaryLabel),
          ),
        ),
        InsetSection(
          header: 'Appearance',
          children: [
            ListRow(
              title: 'Dark appearance',
              icon: CupertinoIcons.moon_fill,
              iconColor: colors.indigo,
              trailing: PrismSwitch(
                label: 'Dark appearance',
                value: model.dark,
                onChanged: (v) => model.change(() => model.dark = v),
              ),
            ),
            ListRow(
              title: 'Clear material',
              icon: CupertinoIcons.drop_fill,
              iconColor: colors.cyan,
              trailing: PrismSwitch(
                label: 'Clear material',
                value: model.clear,
                onChanged: (v) => model.change(() => model.clear = v),
              ),
            ),

            if (PrismSystemChrome.of(context)?.verticalBarEdge != null)
              ListRow(
                title: 'Side bar',
                subtitle: 'Bars beside the content on iPhone Duo',
                icon: CupertinoIcons.sidebar_right,
                iconColor: colors.green,
                trailing: PrismSwitch(
                  label: 'Side bar',
                  value: model.verticalBar,
                  onChanged: model.setVerticalBar,
                ),
              ),
            ListRow(
              title: 'Sidebar',
              subtitle: 'Tabs in a sidebar on wide windows',
              icon: CupertinoIcons.sidebar_left,
              iconColor: colors.purple,
              trailing: PrismSwitch(
                label: 'Sidebar',
                value: model.sidebar,
                onChanged: (v) => model.change(() => model.sidebar = v),
              ),
            ),
            ListRow(
              title: 'Tab labels',
              icon: CupertinoIcons.textformat,
              iconColor: colors.orange,
              trailing: PrismSwitch(
                label: 'Tab labels',
                value: model.labels,
                onChanged: (v) => model.change(() => model.labels = v),
              ),
            ),
          ],
        ),
        InsetSection(
          header: 'Accent',
          footer: 'Buttons, switches and the selected tab use your accent.',
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final entry in colors.accents.entries)
                    PrismPressable(
                      label: 'Use ${entry.key} tint',
                      selected: model.accent == entry.key,
                      onPressed: () =>
                          model.change(() => model.accent = entry.key),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: entry.value,
                          shape: BoxShape.circle,
                          border: model.accent == entry.key
                              ? Border.all(color: colors.cell, width: 3)
                              : null,
                          boxShadow: model.accent == entry.key
                              ? [BoxShadow(color: entry.value, spreadRadius: 2)]
                              : null,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        InsetSection(
          header: 'Optics',
          footer:
              'Device settings apply by default. Adjusting these sliders '
              'customizes the preview; Whole app applies those values '
              'throughout.',
          children: [
            SliderRow(
              title: 'Frost',
              value: model.frost,
              min: 0,
              max: 12,
              display: model.frost.toStringAsFixed(1),
              onChanged: (v) => model.change(() {
                model.previewOptics = true;
                model.frost = v;
              }),
            ),
            SliderRow(
              title: 'Refraction',
              value: model.refraction,
              min: 0,
              max: 64,
              display: '${model.refraction.round()}',
              onChanged: (v) => model.change(() {
                model.previewOptics = true;
                model.refraction = v;
              }),
            ),

            ListenableBuilder(
              listenable: Listenable.merge([
                PrismSystemChrome.deviceGlassTintAmount,
                PrismSystemChrome.reduceTransparency,
              ]),
              builder: (context, _) {
                final tint = PrismSystemChrome.deviceGlassTintAmount.value;
                final reduced = PrismSystemChrome.reduceTransparency.value;
                return ListRow(
                  key: const ValueKey('device-glass'),
                  title: 'Device glass',
                  subtitle: reduced
                      ? 'Reduce Transparency on'
                      : 'Settings › Appearance › Liquid Glass',
                  icon: CupertinoIcons.device_phone_portrait,
                  iconColor: colors.indigo,
                  trailing: Text(
                    tint == null ? '—' : tint.toStringAsFixed(2),
                    style: TextStyle(color: colors.secondaryLabel),
                  ),
                );
              },
            ),
            ListRow(
              title: 'Whole app',
              icon: CupertinoIcons.square_stack_3d_up,
              iconColor: colors.teal,
              trailing: PrismSwitch(
                label: 'Whole app',
                value: model.globalOptics,
                onChanged: (v) => model.change(() => model.globalOptics = v),
              ),
            ),
          ],
        ),
        InsetSection(
          header: 'Artwork',
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: PrismSegmentedControl<int>(
                label: 'Artwork',
                selectedValue: model.wallpaper,
                onValueChanged: (v) => model.change(() => model.wallpaper = v),
                children: {
                  for (var i = 0; i < Art.names.length; i++)
                    i: Text(Art.names[i]),
                },
              ),
            ),
          ],
        ),
        InsetSection(
          children: [
            PrismPressable(
              label: 'Restore defaults',
              onPressed: model.reset,
              child: SizedBox(
                height: 52,
                child: Center(
                  child: Text(
                    'Restore Defaults',
                    style: TextStyle(fontSize: 17, color: colors.red),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// A searchable library of component demonstrations.
class LibraryPage extends StatefulWidget {
  /// Creates a [LibraryPage].
  const new({
    super.key,
    required this.model,
    required this.search,
    required this.focus,
    required this.open,
    this.controller,
  });

  /// Shared showcase appearance and interaction state.
  final ShowcaseModel model;

  /// The controller holding the library search query.
  final TextEditingController search;

  /// The focus node for the library search field.
  final FocusNode focus;

  /// Called to open the selected component demonstration.
  final ValueChanged<ComponentInfo> open;

  /// The optional controller for the page scroll view.
  final ScrollController? controller;
  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  @override
  Widget build(BuildContext context) {
    final query = widget.search.text.trim().toLowerCase();
    final results = components
        .where((c) => '${c.title} ${c.subtitle}'.toLowerCase().contains(query))
        .toList();
    return LargeTitlePage(
      title: 'Library',
      subtitle: 'Every component, with a live preview.',
      controller: widget.controller,
      children: [
        PrismSearchField(
          key: const ValueKey('library-search'),
          controller: widget.search,
          focusNode: widget.focus,
          placeholder: 'Search components',
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 24),
        if (results.isEmpty)
          InsetSection(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 22, 16, 18),
                child: Column(
                  children: [
                    const Text(
                      'Nothing here just yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Try “glass”, “slider” or “button”.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 15, color: muted(context)),
                    ),
                    const SizedBox(height: 16),
                    PrismButton(
                      label: 'Reset library search',
                      onPressed: () {
                        widget.search.clear();
                        setState(() {});
                      },
                      child: const Text('Clear Search'),
                    ),
                  ],
                ),
              ),
            ],
          )
        else
          InsetSection(
            header:
                '${results.length} '
                '${results.length == 1 ? 'component' : 'components'}',
            children: [
              for (final info in results)
                ComponentRow(info: info, onPressed: () => widget.open(info)),
            ],
          ),
      ],
    );
  }
}

/// A library row that opens a component demonstration.
class ComponentRow extends StatelessWidget {
  /// Creates a [ComponentRow].
  const new({super.key, required this.info, required this.onPressed});

  /// The component metadata displayed on this page.
  final ComponentInfo info;

  /// Called when the user activates this widget.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => ListRow(
    title: info.title,
    subtitle: info.subtitle,
    icon: info.icon,
    iconColor: info.color,
    label: 'Explore ${info.title}',
    onPressed: onPressed,
  );
}

/// A labeled slider with a formatted value.
class SliderRow extends StatelessWidget {
  /// Creates a [SliderRow].
  const new({
    super.key,
    required this.title,
    required this.value,
    required this.display,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
  });

  /// The primary text displayed by this widget.
  final String title;

  /// The formatted slider value shown beside its title.
  final String display;

  /// The current slider value.
  final double value;

  /// The minimum slider value.
  final double min;

  /// The maximum slider value.
  final double max;

  /// Called with the updated slider value.
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(title, style: const TextStyle(fontSize: 17))),
            Text(
              display,
              style: TextStyle(fontSize: 17, color: muted(context)),
            ),
          ],
        ),
        PrismSlider(
          label: title,
          value: value,
          min: min,
          max: max,
          onChanged: onChanged,
        ),
      ],
    ),
  );
}

/// A button that toggles the shared favorite state.
class FavoriteButton extends StatelessWidget {
  /// Creates a [FavoriteButton].
  const new({super.key, required this.model});

  /// Shared showcase appearance and interaction state.
  final ShowcaseModel model;

  @override
  Widget build(BuildContext context) => PrismButton(
    label: 'Favorite',
    selected: model.favorite,
    style: const PrismButtonStyle(
      shape: PrismShape.circle,
      padding: EdgeInsets.all(12),
    ),
    onPressed: () => model.change(() => model.favorite = !model.favorite),
    child: Icon(
      model.favorite ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
      size: 22,
      color: model.favorite ? PrismColors.of(context).pink : null,
    ),
  );
}
