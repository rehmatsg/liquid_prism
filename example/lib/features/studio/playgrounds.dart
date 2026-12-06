import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/studio/studio_model.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';

/// A live glass experiment on the Studio wallpaper.
class StudioPlayground extends StatefulWidget {
  /// Creates the selected experiment.
  const new({
    super.key,
    required this.mode,
    this.previewHeight,
    this.controlsTop,
  });

  /// The experiment to run.
  final StudioMode mode;

  /// The available preview height before a horizontal hinge.
  final double? previewHeight;

  /// The starting point for controls below a horizontal hinge.
  final double? controlsTop;

  @override
  State<StudioPlayground> createState() => _StudioPlaygroundState();
}

class _StudioPlaygroundState extends State<StudioPlayground> {
  var _visible = false;
  PrismTransition _transition = PrismTransition.matchedGeometry;
  var _separation = .86;
  var _mergeSpacing = 44.0;

  bool get _merging => widget.mode == StudioMode.merge;

  void _toggleGlass() => setState(() => _visible = !_visible);

  @override
  Widget build(BuildContext context) {
    final preview = _merging ? _mergePreview() : _motionPreview();
    final colors = PrismColors.of(context);
    final controls = Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: PrismSurface(
          shape: const PrismShape.rect(cornerRadius: 26),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: Space.s),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    Space.l,
                    Space.xs,
                    Space.l,
                    Space.s,
                  ),
                  child: Text(
                    _merging
                        ? 'Drag the right lens or adjust the gap.'
                        : 'Tap the glass control to show or hide the lenses.',
                    style: AppText.subheadline.copyWith(color: colors.label),
                  ),
                ),
                if (_merging) ...[
                  SliderRow(
                    label: 'Gap',
                    value: _separation,
                    format: (value) => '${(value * 100).round()}%',
                    onChanged: (value) => setState(() => _separation = value),
                  ),
                  SliderRow(
                    label: 'Merge Distance',
                    value: _mergeSpacing,
                    max: 64,
                    format: (value) => '${value.round()} pt',
                    onChanged: (value) => setState(() => _mergeSpacing = value),
                  ),
                ] else
                  ChoiceRow<PrismTransition>(
                    label: 'Transition',
                    value: _transition,
                    options: const {
                      PrismTransition.matchedGeometry: 'Matched',
                      PrismTransition.materialize: 'Materialize',
                    },
                    onChanged: (value) => setState(() => _transition = value),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final split = widget.controlsTop;
        if (split != null && split > 0 && split < height) {
          return Stack(
            children: [
              SizedBox(
                height: math.max(0, widget.previewHeight!),
                child: Center(child: preview),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: height - split),
                  child: controls,
                ),
              ),
            ],
          );
        }
        return Column(
          children: [
            Expanded(child: Center(child: preview)),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: height * .53),
              child: controls,
            ),
          ],
        );
      },
    );
  }

  Widget _motionPreview() => PrismGroup(
    spacing: _transition == PrismTransition.matchedGeometry ? 18 : 0,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrismButton.icon(
            key: const ValueKey('studio-motion-toggle'),
            label: _visible ? 'Hide glass' : 'Show glass',
            icon: Icon(_visible ? CupertinoIcons.minus : CupertinoIcons.plus),
            variant: PrismButtonVariant.prominent,
            style: const PrismButtonStyle(minimumSize: Size.square(60)),
            onPressed: _toggleGlass,
          ),
          for (final (label, icon) in const [
            ('Sparkle', CupertinoIcons.sparkles),
            ('Droplet', CupertinoIcons.drop_fill),
          ])
            Padding(
              padding: const EdgeInsetsDirectional.only(start: Space.m),
              child: SizedBox.square(
                dimension: 56,
                child: PrismVisibility(
                  visible: _visible,
                  transition: _transition,
                  child: PrismSurface(
                    shape: PrismShape.circle,
                    glass: PrismGlass.regular.interactive(),
                    child: Icon(
                      icon,
                      color: const Color(0xFFFFFFFF),
                      semanticLabel: label,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );

  Widget _mergePreview() => LayoutBuilder(
    builder: (context, constraints) {
      final size = constraints.biggest;
      final diameter = math.min<double>(
        96,
        math.min(size.width / 3.4, size.height),
      );
      if (diameter < 1) return const SizedBox.shrink();
      final reach = math.max(
        diameter * .72,
        size.width.clamp(0, 340) - diameter,
      );
      final distance = reach * _separation + diameter * .28 * (1 - _separation);
      final midpoint = size.width / 2;
      final colors = PrismColors.of(context);
      Widget lens(Color color, IconData icon) => PrismSurface(
        shape: PrismShape.circle,
        glass: PrismGlass.regular.tint(color).interactive(),
        child: SizedBox.square(
          dimension: diameter,
          child: Icon(
            icon,
            size: diameter * .34,
            color: const Color(0xFFFFFFFF),
          ),
        ),
      );

      return PrismGroup(
        spacing: _mergeSpacing,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              left: midpoint - reach / 2 - diameter / 2,
              top: (size.height - diameter) / 2,
              child: lens(colors.blue, CupertinoIcons.drop_fill),
            ),
            Positioned(
              left: midpoint - reach / 2 + distance - diameter / 2,
              top: (size.height - diameter) / 2,
              child: Semantics(
                label: 'Movable lens',
                hint: 'Drag toward the other lens to merge',
                child: GestureDetector(
                  key: const ValueKey('studio-merge-lens'),
                  onHorizontalDragUpdate: (details) => setState(() {
                    _separation =
                        (_separation +
                                details.delta.dx / (reach - diameter * .28))
                            .clamp(0, 1);
                  }),
                  child: lens(colors.pink, CupertinoIcons.sparkles),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
