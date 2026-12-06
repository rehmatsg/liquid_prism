import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demo_page.dart';
import 'package:liquid_prism_example/features/components/pages/scaffold_lab/scaffold_lab_page.dart';
import 'package:liquid_prism_example/features/components/pages/sheet_route.dart';
import 'package:liquid_prism_example/shared/design.dart';
import 'package:liquid_prism_example/shared/form_rows.dart';
import 'package:liquid_prism_example/shared/wallpaper_view.dart';

/// Sheets: a scaffold inside a sheet, and a sheet that stretches.
class SheetsDemo extends StatelessWidget {
  /// Creates the page.
  const new({super.key});

  static void _note(BuildContext context) =>
      Navigator.of(context, rootNavigator: true).push(
        ShowcaseSheetRoute.fitted(
          context,
          scrollableBuilder: (context, controller) =>
              _NoteSheet(controller: controller),
        ),
      );

  static void _lab(BuildContext context) =>
      Navigator.of(context, rootNavigator: true).push(
        ShowcaseSheetRoute.fitted(
          context,
          scrollableBuilder: (context, controller) =>
              ScaffoldLabPage(sheet: true, scrollController: controller),
        ),
      );

  static void _stretchy(BuildContext context) => showCupertinoModalPopup<void>(
    context: context,
    builder: (context) => const _StretchySheet(),
  );

  @override
  Widget build(BuildContext context) => DemoPage(
    id: 'sheets',
    wallpaper: 2,
    preview: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        PrismButton(
          key: const ValueKey('sheets-open'),
          label: 'New Note',
          icon: const Icon(CupertinoIcons.square_pencil),
          variant: PrismButtonVariant.prominent,
          onPressed: () => _note(context),
        ),
        const SizedBox(height: Space.l),
        const WallpaperCaption('A page in a sheet keeps its own bar.'),
      ],
    ),
    sections: [
      PrismFormSection(
        header: const Text('Sheets'),
        footer: const Text(
          'A PrismScaffold with sheet set lays out for a sheet: no status '
          'bar, a close button and, beside a sensor bar, its own rail.',
        ),
        children: [
          LinkRow(
            label: 'Note',
            subtitle: 'A short form in a sheet',
            onTap: () => _note(context),
          ),
          LinkRow(
            key: const ValueKey('open-lab-sheet'),
            label: 'Scaffold Lab in a Sheet',
            subtitle: 'Every page option, inside a sheet',
            onTap: () => _lab(context),
          ),
          LinkRow(
            key: const ValueKey('open-stretchy-sheet'),
            label: 'Stretchable Sheet',
            subtitle: 'Rubber-band resistance when pulled up',
            onTap: () => _stretchy(context),
          ),
        ],
      ),
    ],
  );
}

class _NoteSheet extends StatelessWidget {
  const new({required this.controller});

  final ScrollController controller;

  @override
  Widget build(BuildContext context) => PrismScaffold(
    sheet: true,
    scrollController: controller,
    backgroundColor: PrismColors.of(context).systemGroupedBackground,
    title: const Text('New Note'),
    leading: PrismBackButton(
      close: true,
      onPressed: () => Navigator.of(context).pop(),
    ),
    toolbar: [
      PrismToolbarItem(
        label: 'Done',
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
    slivers: const [
      SliverToBoxAdapter(
        child: PrismFormSection(
          children: [
            PrismTextField(placeholder: 'Title'),
            PrismTextField(
              placeholder: 'Write something',
              minLines: 6,
              maxLines: 12,
            ),
          ],
        ),
      ),
    ],
  );
}

class _StretchySheet extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final colors = PrismColors.of(context);
    return PrismStretch(
      physics: PrismStretchPhysics.sheet,
      alignment: Alignment.bottomCenter,
      allowDown: false,
      allowLeft: false,
      allowRight: false,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: -64,
            height: 68,
            child: ColoredBox(color: colors.cell),
          ),
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.cell,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(32),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  Space.xl,
                  Space.m,
                  Space.xl,
                  Space.xl,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 38,
                      height: 5,
                      decoration: BoxDecoration(
                        color: colors.tertiaryLabel,
                        borderRadius: BorderRadius.circular(2.5),
                      ),
                    ),
                    const SizedBox(height: Space.l),
                    Text(
                      'Pull Me Up',
                      style: AppText.title3.copyWith(color: colors.label),
                    ),
                    const SizedBox(height: Space.s),
                    Text(
                      'The sheet stretches against the same rubber band '
                      'iOS uses past a scroll edge.',
                      textAlign: TextAlign.center,
                      style: AppText.subheadline.copyWith(
                        color: colors.secondaryLabel,
                      ),
                    ),
                    const SizedBox(height: Space.xl),
                    PrismButton(
                      label: 'Done',
                      variant: PrismButtonVariant.prominent,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
