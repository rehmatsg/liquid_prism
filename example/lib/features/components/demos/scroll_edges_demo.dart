import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

import 'package:liquid_prism_example/data/wallpapers.dart';
import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';

/// Scroll edges: a bar's soft or hard edge, scroll fades and the primitive.
class ScrollEdgesDemo extends StatefulWidget {
  /// Creates the page.
  const new({super.key});

  @override
  State<ScrollEdgesDemo> createState() => _ScrollEdgesDemoState();
}

class _ScrollEdgesDemoState extends State<ScrollEdgesDemo> {
  final _scroll = ScrollController();
  PrismScrollEdgeVariant _variant = PrismScrollEdgeVariant.soft;
  double _sigma = 3;
  int _likes = 0;

  static const double _bar = 60;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DemoPage(
    id: 'scroll-edges',
    wallpaper: 7,
    previewHeight: 320,
    preview: SizedBox(
      height: 280,
      child: ClipRSuperellipse(
        borderRadius: BorderRadius.circular(22),
        child: PrismGroup(
          child: Stack(
            fit: StackFit.expand,
            children: [
              ListView.builder(
                key: const ValueKey('scroll-edges-list'),
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(
                  Space.m,
                  _bar + Space.s,
                  Space.m,
                  Space.m,
                ),
                itemCount: 24,
                itemBuilder: (context, index) => Container(
                  margin: const EdgeInsets.only(bottom: Space.s),
                  padding: const EdgeInsets.all(Space.l),
                  decoration: ShapeDecoration(
                    color: HSLColor.fromAHSL(
                      1,
                      (index * 23) % 360,
                      .7,
                      .6,
                    ).toColor(),
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    'Row ${index + 1} stays sharp until it meets the bar',
                    style: AppText.subheadline.copyWith(
                      color: const Color(0xFF111111),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: _bar,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ListenableBuilder(
                      listenable: _scroll,
                      builder: (context, _) => PrismScrollEdge(
                        progress: PrismScrollEdge.progressFor(
                          _scroll.hasClients ? _scroll.offset : 0,
                        ),
                        style: PrismScrollEdgeStyle(
                          variant: _variant,
                          sigma: _sigma,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: Space.s),
                      child: Row(
                        children: [
                          PrismToolbar.group(
                            items: [
                              PrismToolbarItem(
                                icon: const Icon(CupertinoIcons.arrow_up),
                                label: 'Back to top',
                                onPressed: () => _scroll.animateTo(
                                  0,
                                  duration: const Duration(milliseconds: 350),
                                  curve: Curves.easeOutCubic,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          PrismToolbar.group(
                            items: [
                              PrismToolbarItem(
                                icon: Icon(
                                  _likes.isOdd
                                      ? CupertinoIcons.heart_fill
                                      : CupertinoIcons.heart,
                                ),
                                label: 'Like',
                                onPressed: () => setState(() => _likes++),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    sections: [
      PrismFormSection(
        header: const Text('Bar edge'),
        footer: const Text(
          'Soft blurs and fades past the bar. Hard stops at the bar with a '
          'hairline, as under a bar with a background. The glass refracts '
          'the content as it is, before the effect.',
        ),
        children: [
          ChoiceRow<PrismScrollEdgeVariant>(
            label: 'Variant',
            value: _variant,
            options: const {
              PrismScrollEdgeVariant.soft: 'Soft',
              PrismScrollEdgeVariant.hard: 'Hard',
            },
            onChanged: (value) => setState(() => _variant = value),
          ),
          SliderRow(
            label: 'Blur',
            value: _sigma,
            max: 12,
            format: (value) => value.toStringAsFixed(1),
            onChanged: (value) => setState(() => _sigma = value),
          ),
        ],
      ),
      const PrismFormSection(
        header: Text('Scroll fade'),
        footer: Text(
          'PrismScrollEdge.fade softens whichever edge content runs past.',
        ),
        children: [Padding(padding: EdgeInsets.all(Space.l), child: _Chips())],
      ),
      const PrismFormSection(
        header: Text('Edge blur primitive'),
        footer: Text(
          'PrismEdgeBlur blurs and fades up to two opposite edges of any '
          'child, along a smoothstep.',
        ),
        children: [_EdgeBlurSample()],
      ),
    ],
  );
}

class _Chips extends StatelessWidget {
  const new();

  static const _names = [
    'Aurora',
    'Spectrum',
    'Lake',
    'Terracotta',
    'Atrium',
    'Bloom',
    'Tide',
    'Nightfall',
    'Harbor',
    'Moss',
  ];

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    return SizedBox(
      height: 40,
      child: PrismScrollEdge.fade(
        key: const ValueKey('scroll-fade'),
        axis: Axis.horizontal,
        style: const PrismScrollEdgeStyle(extent: 48, sigma: 3),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: _names.length,
          separatorBuilder: (context, index) => const SizedBox(width: Space.s),
          itemBuilder: (context, index) => Container(
            padding: const EdgeInsets.symmetric(horizontal: Space.l),
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: colors.tertiarySystemFill,
              shape: const StadiumBorder(),
            ),
            child: Text(
              _names[index],
              style: AppText.subheadline.copyWith(color: colors.label),
            ),
          ),
        ),
      ),
    );
  }
}

class _EdgeBlurSample extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(Space.l),
    child: ClipRSuperellipse(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 160,
        child: PrismEdgeBlur(
          edges: const [
            PrismEdgeBlurStrip(
              edge: PrismEdge.top,
              extent: 80,
              sigma: 6,
              plateau: .3,
            ),
            PrismEdgeBlurStrip(
              edge: PrismEdge.bottom,
              extent: 60,
              sigma: 4,
              plateau: .2,
            ),
          ],
          child: SizedBox.expand(
            child: Image(image: wallpapers[2].image, fit: BoxFit.cover),
          ),
        ),
      ),
    ),
  );
}
