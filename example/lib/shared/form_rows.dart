import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

import 'package:liquid_prism_example/shared/design.dart';

/// A form row holding a labelled switch.
class SwitchRow extends StatelessWidget {
  /// Creates a switch row.
  const new({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.leading,
  });

  /// The row title, read with the switch as one element.
  final String label;

  /// Whether the switch is on.
  final bool value;

  /// Called with the new value; null disables the switch.
  final ValueChanged<bool>? onChanged;

  /// An optional symbol tile before the label.
  final Widget? leading;

  @override
  Widget build(BuildContext context) => PrismFormRow(
    leading: leading,
    label: Text(label),
    trailing: PrismSwitch(value: value, onChanged: onChanged),
  );
}

/// A form row with a label above a segmented control that fills the row.
class ChoiceRow<T extends Object> extends StatelessWidget {
  /// Creates a choice row.
  const new({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  /// The row title, also the control's accessible name.
  final String label;

  /// The selected option.
  final T value;

  /// The options and their names, in order.
  final Map<T, String> options;

  /// Called with the chosen option; null disables the control.
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: Space.page,
      vertical: Space.m,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ExcludeSemantics(
          child: Opacity(
            opacity: PrismPresence.of(context),
            child: Text(
              label,
              style: AppText.body.copyWith(
                color: PrismColors.of(context).label,
              ),
            ),
          ),
        ),
        const SizedBox(height: Space.s),
        LayoutBuilder(
          builder: (context, constraints) => PrismSegmentedControl<T>(
            label: label,
            selectedValue: value,
            onValueChanged: onChanged,
            style: PrismSegmentedStyle(width: constraints.maxWidth),
            children: {
              for (final entry in options.entries)
                entry.key: Opacity(
                  opacity: PrismPresence.of(context),
                  child: Text(
                    entry.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            },
          ),
        ),
      ],
    ),
  );
}

/// A form row with a label, its formatted value and a slider beneath.
class SliderRow extends StatelessWidget {
  /// Creates a slider row.
  const new({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.neutralValue,
    this.enabledMin,
    this.enabledMax,
    this.ticks,
    this.snapsToTicks = false,
    this.minimumValueLabel,
    this.maximumValueLabel,
    this.format,
    this.style,
  });

  /// The row title, also the slider's accessible name.
  final String label;

  /// The current value.
  final double value;

  /// Called with the new value; null disables the slider.
  final ValueChanged<double>? onChanged;

  /// The smallest value.
  final double min;

  /// The largest value.
  final double max;

  /// The number of steps, or null for a continuous slider.
  final int? divisions;

  /// The value the fill grows from, or null to fill from [min].
  final double? neutralValue;

  /// The lowest value the slider accepts.
  final double? enabledMin;

  /// The highest value the slider accepts.
  final double? enabledMax;

  /// Tick marks under the track.
  final List<PrismSliderTick>? ticks;

  /// Whether the slider only accepts tick values.
  final bool snapsToTicks;

  /// A widget before the track.
  final Widget? minimumValueLabel;

  /// A widget after the track.
  final Widget? maximumValueLabel;

  /// Formats the value shown beside the label; two decimals when null.
  final String Function(double value)? format;

  /// Visual overrides for the slider.
  final PrismSliderStyle? style;

  String _shown(double value) =>
      format?.call(value) ?? value.toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.page,
        Space.m,
        Space.page,
        Space.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ExcludeSemantics(
            child: Opacity(
              opacity: PrismPresence.of(context),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: AppText.body.copyWith(color: colors.label),
                    ),
                  ),
                  Text(
                    _shown(value),
                    style: AppText.body.copyWith(
                      color: colors.secondaryLabel,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
          PrismSlider(
            label: label,
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            neutralValue: neutralValue,
            enabledMin: enabledMin,
            enabledMax: enabledMax,
            ticks: ticks,
            snapsToTicks: snapsToTicks,
            minimumValueLabel: minimumValueLabel,
            maximumValueLabel: maximumValueLabel,
            semanticFormatterCallback: _shown,
            onChanged: onChanged,
            style: style,
          ),
        ],
      ),
    );
  }
}

/// A form row's title with a smaller line beneath it.
class TwoLineLabel extends StatelessWidget {
  /// Creates the label.
  const new({super.key, required this.title, required this.subtitle});

  /// The first line.
  final String title;

  /// The line under it.
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title),
      Text(
        subtitle,
        style: AppText.footnote.copyWith(
          color: PrismColors.of(context).secondaryLabel,
        ),
      ),
    ],
  );
}

/// A form row that opens something, with a chevron.
class LinkRow extends StatelessWidget {
  /// Creates a link row.
  const new({
    super.key,
    required this.label,
    required this.onTap,
    this.leading,
    this.value,
    this.subtitle,
  });

  /// The row title.
  final String label;

  /// An optional line under the title.
  final String? subtitle;

  /// Called when the row is tapped.
  final VoidCallback onTap;

  /// An optional symbol tile before the label.
  final Widget? leading;

  /// Optional detail text before the chevron.
  final String? value;

  @override
  Widget build(BuildContext context) => PrismFormRow(
    leading: leading,
    label: switch (subtitle) {
      null => Text(label),
      final subtitle => TwoLineLabel(title: label, subtitle: subtitle),
    },
    onTap: onTap,
    trailing: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (value case final value?)
          Text(
            value,
            style: AppText.body.copyWith(
              color: PrismColors.of(context).secondaryLabel,
            ),
          ),
        const SizedBox(width: Space.xs),
        Icon(
          CupertinoIcons.chevron_forward,
          size: 15,
          color: PrismColors.of(context).tertiaryLabel,
        ),
      ],
    ),
  );
}
