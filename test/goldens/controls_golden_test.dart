import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

final class _TolerantGoldenFileComparator extends LocalFileComparator {
  new(super.testFile, {required this.tolerance});

  final double tolerance;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    try {
      if (result.passed || result.diffPercent <= tolerance) return true;
      final error = await generateFailureOutput(result, golden, basedir);
      throw FlutterError(error);
    } finally {
      result.dispose();
    }
  }
}

void main() {
  late GoldenFileComparator previousComparator;

  setUp(() {
    previousComparator = goldenFileComparator;
    if (previousComparator is LocalFileComparator) {
      final base = (previousComparator as LocalFileComparator).basedir;
      goldenFileComparator = _TolerantGoldenFileComparator(
        base.resolve('controls_golden_test.dart'),
        tolerance: 0.02,
      );
    }
  });

  tearDown(() {
    goldenFileComparator = previousComparator;
  });

  Widget buildControlsSheet({
    required Brightness brightness,
    required bool highContrast,
    required TextDirection textDirection,
    required TextEditingController searchController,
  }) {
    final backgroundColors = brightness == Brightness.dark
        ? const [Color(0xFF141824), Color(0xFF232B3E)]
        : const [Color(0xFFE7EEF7), Color(0xFFF6EFE6)];

    return CupertinoApp(
      debugShowCheckedModeBanner: false,
      theme: CupertinoThemeData(brightness: brightness),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(platformBrightness: brightness, highContrast: highContrast),
        child: Directionality(
          textDirection: textDirection,
          child: PrismTheme(
            data: PrismThemeData(brightness: brightness),
            child: child!,
          ),
        ),
      ),
      home: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: backgroundColors,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  PrismButton(
                    label: 'Regular',
                    onPressed: () {},
                    child: const Text('Regular'),
                  ),
                  PrismButton(
                    label: 'Prominent',
                    style: const PrismButtonStyle(
                      variant: PrismButtonVariant.prominent,
                    ),
                    onPressed: () {},
                    child: const Text('Prominent'),
                  ),
                  PrismButton(
                    label: 'Bordered',
                    style: const PrismButtonStyle(
                      variant: PrismButtonVariant.bordered,
                    ),
                    onPressed: () {},
                    child: const Text('Bordered'),
                  ),
                  PrismButton(
                    label: 'Borderless',
                    style: const PrismButtonStyle(
                      variant: PrismButtonVariant.borderless,
                    ),
                    onPressed: () {},
                    child: const Text('Borderless'),
                  ),
                  PrismButton(
                    label: 'Plain',
                    style: const PrismButtonStyle(
                      variant: PrismButtonVariant.plain,
                    ),
                    onPressed: () {},
                    child: const Text('Plain'),
                  ),
                  PrismButton(
                    label: 'Delete',
                    role: PrismButtonRole.destructive,
                    onPressed: () {},
                    child: const Text('Delete'),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  PrismSwitch(value: true, label: 'Enabled', onChanged: (_) {}),
                  const SizedBox(width: 16),
                  PrismSwitch(
                    value: false,
                    label: 'Disabled',
                    onChanged: (_) {},
                  ),
                ],
              ),
              const SizedBox(height: 14),
              PrismSlider(
                value: 0.6,
                label: 'Level',
                ticks: const [
                  PrismSliderTick(0),
                  PrismSliderTick(0.25),
                  PrismSliderTick(0.5),
                  PrismSliderTick(0.75),
                  PrismSliderTick(1),
                ],
                onChanged: (_) {},
              ),
              const SizedBox(height: 14),
              PrismSegmentedControl<int>(
                selectedValue: 1,
                onValueChanged: (_) {},
                children: const {
                  0: Text('Day'),
                  1: Text('Week'),
                  2: Text('Month'),
                },
              ),
              const SizedBox(height: 14),
              PrismSearchField(
                controller: searchController,
                placeholder: 'Search controls',
              ),
              const SizedBox(height: 14),
              PrismFormSection(
                header: const Text('Preferences'),
                footer: const Text('Frosted fallback appearance'),
                style: const PrismFormStyle(margin: EdgeInsets.zero),
                children: [
                  PrismFormRow(
                    label: const Text('Theme'),
                    trailing: Text(
                      brightness == Brightness.dark ? 'Dark' : 'Light',
                    ),
                  ),
                  PrismFormRow(
                    label: const Text('Contrast'),
                    trailing: Text(highContrast ? 'High' : 'Standard'),
                  ),
                ],
              ),
              const Spacer(),
              Center(
                child: PrismTabBar(
                  selectedIndex: 0,
                  onSelected: (_) {},
                  tabs: const [
                    PrismTab(
                      icon: Icon(CupertinoIcons.sparkles),
                      label: 'Explore',
                    ),
                    PrismTab(
                      icon: Icon(CupertinoIcons.slider_horizontal_3),
                      label: 'Studio',
                    ),
                    PrismTab(
                      icon: Icon(CupertinoIcons.gear),
                      label: 'Settings',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  const cases = [
    (
      name: 'light',
      brightness: Brightness.light,
      highContrast: false,
      direction: TextDirection.ltr,
    ),
    (
      name: 'dark',
      brightness: Brightness.dark,
      highContrast: false,
      direction: TextDirection.ltr,
    ),
    (
      name: 'high_contrast',
      brightness: Brightness.light,
      highContrast: true,
      direction: TextDirection.ltr,
    ),
    (
      name: 'rtl',
      brightness: Brightness.light,
      highContrast: false,
      direction: TextDirection.rtl,
    ),
  ];

  for (final config in cases) {
    testWidgets('frosted fallback controls golden (${config.name})', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(420, 780);
      addTearDown(tester.view.reset);

      final searchController = TextEditingController();
      addTearDown(searchController.dispose);

      await tester.pumpWidget(
        RepaintBoundary(
          key: const ValueKey('golden-root'),
          child: buildControlsSheet(
            brightness: config.brightness,
            highContrast: config.highContrast,
            textDirection: config.direction,
            searchController: searchController,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await expectLater(
        find.byKey(const ValueKey('golden-root')),
        matchesGoldenFile('baselines/controls_${config.name}.png'),
      );
      expect(tester.takeException(), isNull);
    });
  }
}
