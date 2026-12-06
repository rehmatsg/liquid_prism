import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/data/wallpapers.dart';
import 'package:liquid_prism_example/features/components/catalogue.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/page_layout.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// The template of every catalogue page: a live preview over a wallpaper,
/// the introduction, then sections of variants, states and options.
class DemoPage extends StatelessWidget {
  /// Creates the page for the catalogue entry [id].
  const new({
    super.key,
    required this.id,
    required this.preview,
    this.sections = const [],
    this.wallpaper = 0,
    this.previewHeight = 300,
    this.toolbar = const [],
  });

  /// The catalogue entry's identifier.
  final String id;

  /// The live preview, centred over the wallpaper.
  final Widget preview;

  /// Sections below the introduction, usually [PrismFormSection]s.
  final List<Widget> sections;

  /// The index of the wallpaper behind the preview.
  final int wallpaper;

  /// The preview's height before text scaling.
  final double previewHeight;

  /// Actions in the bar.
  final List<PrismToolbarContent> toolbar;

  /// The key of the preview area, for tests.
  static const ValueKey<String> previewKey = ValueKey('demo-preview');

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    final entry = catalogue.firstWhere((entry) => entry.id == id);
    return PrismScaffold(
      backgroundColor: colors.groupedBackground,
      title: Text(entry.title),
      toolbar: toolbar,
      body: PageScrollView(
        slivers: [
          SliverList.list(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.page,
                  Space.s,
                  Space.page,
                  0,
                ),
                child: ClipRSuperellipse(
                  borderRadius: BorderRadius.circular(Corner.preview),
                  child: ConstrainedBox(
                    key: previewKey,
                    constraints: BoxConstraints(minHeight: previewHeight),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: WallpaperView(
                            wallpaper: wallpapers[wallpaper],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(Space.page),
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              minHeight: previewHeight - Space.page * 2,
                            ),
                            child: Center(child: preview),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.page * 2,
                  Space.m,
                  Space.page * 2,
                  0,
                ),
                child: Text(
                  entry.summary,
                  style: AppText.subheadline.copyWith(
                    color: colors.secondaryLabel,
                  ),
                ),
              ),
              ...sections,
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.page * 2,
                  Space.xl,
                  Space.page * 2,
                  0,
                ),
                child: Text(
                  entry.symbols.join(' · '),
                  style: AppText.footnote.copyWith(
                    color: colors.tertiaryLabel,
                    fontFamily: 'Menlo',
                    fontSize: 12,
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

/// A row naming a variant or state, with the component at the trailing edge.
class VariantRow extends StatelessWidget {
  /// Creates a variant row.
  const new({super.key, required this.label, required this.child});

  /// What the row shows.
  final String label;

  /// The component in that variant or state.
  final Widget child;

  @override
  Widget build(BuildContext context) => PrismFormRow(
    label: Text(label),
    trailing: Flexible(
      child: Align(alignment: AlignmentDirectional.centerEnd, child: child),
    ),
  );
}

/// A row naming a variant, with a wide component beneath the name.
class VariantBlock extends StatelessWidget {
  /// Creates a variant block.
  const new({super.key, required this.label, required this.child});

  /// What the block shows.
  final String label;

  /// The component in that variant or state.
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      Space.page,
      Space.m,
      Space.page,
      Space.l,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: AppText.body.copyWith(color: PrismColors.of(context).label),
        ),
        const SizedBox(height: Space.m),
        child,
      ],
    ),
  );
}

/// Ink for content drawn straight on a wallpaper.
const Color onWallpaper = Color(0xFFFFFFFF);

/// A caption for content drawn straight on a wallpaper.
class WallpaperCaption extends StatelessWidget {
  /// Creates a caption.
  const new(this.text, {super.key});

  /// The caption.
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: AppText.subheadline.copyWith(
      color: onWallpaper,
      fontWeight: FontWeight.w600,
      shadows: const [Shadow(color: Color(0x66000000), blurRadius: 8)],
    ),
  );
}

/// A whole page laid out at [size] and scaled to fit the preview, so a
/// scaffold can be shown as if on its own window.
///
/// The window has its own size and safe area and no hinge. A scaffold in it
/// still inherits the host page's rail, which no public API can reset, so
/// it passes [placement] to keep its bars where a standalone window would.
class PreviewWindow extends StatelessWidget {
  /// Creates a preview window.
  const new({
    super.key,
    required this.size,
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  /// The window size the page lays out at.
  final Size size;

  /// The page.
  final Widget child;

  /// The safe-area padding the page sees.
  final EdgeInsets padding;

  /// The chrome placement of the page's scaffold.
  static const PrismChromePlacement placement = PrismChromePlacement.bottom;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: size.aspectRatio,
    child: FittedBox(
      child: SizedBox.fromSize(
        size: size,
        child: ClipRSuperellipse(
          borderRadius: BorderRadius.circular(Corner.window),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: size,
              padding: padding,
              viewPadding: padding,
              viewInsets: EdgeInsets.zero,
              displayFeatures: const [],
            ),
            child: child,
          ),
        ),
      ),
    ),
  );
}
