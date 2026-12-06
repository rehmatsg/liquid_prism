import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

import 'package:liquid_prism_example/app/app_settings.dart';
import 'package:liquid_prism_example/shared/design.dart';

/// A row of accent swatches.
class AccentPicker extends StatelessWidget {
  /// Creates the picker.
  const new({super.key, required this.selected, required this.onSelected});

  /// The selected accent's name.
  final String selected;

  /// Called with the chosen accent's name.
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Space.page,
        Space.m,
        Space.page,
        Space.m,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Accent', style: AppText.body.copyWith(color: colors.label)),
          const SizedBox(height: Space.xs),
          Wrap(
            children: [
              for (final name in AppSettings.accents)
                PrismPressable(
                  label:
                      'Use ${name[0].toUpperCase()}${name.substring(1)} '
                      'accent',
                  selected: name == selected,
                  onPressed: () => onSelected(name),
                  child: SizedBox.square(
                    dimension: Space.tap,
                    child: Center(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: colors.accents[name],
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: name == selected
                                ? colors.label.withValues(alpha: .85)
                                : colors.label.withValues(alpha: 0),
                            width: 2.5,
                            strokeAlign: BorderSide.strokeAlignOutside,
                          ),
                        ),
                        child: name == selected
                            ? const Icon(
                                CupertinoIcons.checkmark_alt,
                                size: 18,
                                color: Color(0xFFFFFFFF),
                              )
                            : null,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
