import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';

void main() {
  test(
    'immutable core, style, theme, and menu models implement value equality',
    () {
      expect(
        PrismGlass.clear.tint(const Color(0xFF112233)).interactive(),
        equals(PrismGlass.clear.tint(const Color(0xFF112233)).interactive()),
      );
      expect(
        const PrismShape.rect(cornerRadius: 18),
        equals(const PrismShape.rect(cornerRadius: 18)),
      );
      expect(
        const PrismOptics(frost: 4, refraction: 20),
        equals(const PrismOptics(frost: 4, refraction: 20)),
      );
      expect(
        const PrismOptics(frost: 4).hashCode,
        equals(const PrismOptics(frost: 4).hashCode),
      );
      expect(
        const PrismSpring(response: Duration(milliseconds: 250), bounce: 0.2),
        equals(
          const PrismSpring(response: Duration(milliseconds: 250), bounce: 0.2),
        ),
      );
      expect(
        const PrismSpring.physical(
          SpringDescription(mass: 1, stiffness: 200, damping: 24),
        ),
        equals(
          const PrismSpring.physical(
            SpringDescription(mass: 1, stiffness: 200, damping: 24),
          ),
        ),
      );
      expect(
        const PrismMotion(pressScale: 1.08),
        equals(const PrismMotion(pressScale: 1.08)),
      );
      expect(
        const PrismRubberBand(limit: 40, coefficient: 0.5),
        equals(const PrismRubberBand(limit: 40, coefficient: 0.5)),
      );
      expect(
        const PrismStretchTransform(
          scaleX: 1.05,
          scaleY: 0.96,
          offset: Offset(2, -1),
        ),
        equals(
          const PrismStretchTransform(
            scaleX: 1.05,
            scaleY: 0.96,
            offset: Offset(2, -1),
          ),
        ),
      );
      expect(
        PrismStretchPhysics.native.copyWith(maxStretch: 0.08),
        equals(PrismStretchPhysics.native.copyWith(maxStretch: 0.08)),
      );
      expect(
        PrismStretchPhysics.sheet,
        equals(PrismStretchPhysics.sheet.copyWith()),
      );
      expect(
        const PrismControlMotion(maxStretch: 0.08),
        equals(const PrismControlMotion(maxStretch: 0.08)),
      );
      expect(
        const PrismLensStyle(shadowOpacity: 0.1, rimWidth: 6),
        equals(const PrismLensStyle(shadowOpacity: 0.1, rimWidth: 6)),
      );
      expect(
        const PrismButtonStyle(
          variant: PrismButtonVariant.prominent,
          padding: EdgeInsets.all(12),
        ),
        equals(
          const PrismButtonStyle(
            variant: PrismButtonVariant.prominent,
            padding: EdgeInsets.all(12),
          ),
        ),
      );
      expect(
        const PrismSwitchStyle(scale: 1.2, haptics: false),
        equals(const PrismSwitchStyle(scale: 1.2, haptics: false)),
      );
      expect(
        const PrismSliderStyle(trackHeight: 8, heldScale: 1.5, showTicks: true),
        equals(
          const PrismSliderStyle(
            trackHeight: 8,
            heldScale: 1.5,
            showTicks: true,
          ),
        ),
      );
      expect(
        const PrismSliderStyle(showTicks: true),
        isNot(const PrismSliderStyle(showTicks: false)),
      );
      expect(
        const PrismSliderStyle(tickColor: Color(0xFFFF0000)),
        isNot(const PrismSliderStyle(tickColor: Color(0xFF00FF00))),
      );
      expect(
        const PrismSliderStyle(valueLabelSpacing: 8),
        equals(const PrismSliderStyle(valueLabelSpacing: 8)),
      );
      expect(
        const PrismSliderStyle(valueLabelSpacing: 8).hashCode,
        const PrismSliderStyle(valueLabelSpacing: 8).hashCode,
      );
      expect(
        const PrismSliderStyle(valueLabelSpacing: 8),
        isNot(const PrismSliderStyle(valueLabelSpacing: 4)),
      );
      expect(
        const PrismSliderStyle(valueLabelSpacing: 8)
            .merge(const PrismSliderStyle(valueLabelSpacing: 0))
            .valueLabelSpacing,
        0,
      );
      expect(
        const PrismSliderStyle().copyWith(valueLabelSpacing: 6),
        const PrismSliderStyle(valueLabelSpacing: 6),
      );
      expect(const PrismSliderTick(.75), const PrismSliderTick(.75));
      expect(
        const PrismSliderTick(.75).hashCode,
        const PrismSliderTick(.75).hashCode,
      );
      expect(const PrismSliderTick(.5), isNot(const PrismSliderTick(.75)));
      expect(
        const PrismSegmentedStyle(trackHeight: 36),
        equals(const PrismSegmentedStyle(trackHeight: 36)),
      );
      expect(
        const PrismSearchStyle(height: 50, showCancelButton: false),
        equals(const PrismSearchStyle(height: 50, showCancelButton: false)),
      );
      expect(
        const PrismSearchStyle(
          scopeSpacing: 8,
          scopeStyle: PrismSegmentedStyle(trackHeight: 36),
          tokenColor: Color(0xFF112233),
        ),
        equals(
          const PrismSearchStyle(
            scopeSpacing: 8,
            scopeStyle: PrismSegmentedStyle(trackHeight: 36),
            tokenColor: Color(0xFF112233),
          ),
        ),
      );
      expect(
        const PrismSearchStyle(selectedTokenColor: Color(0xFF112233)),
        isNot(const PrismSearchStyle(selectedTokenColor: Color(0xFF332211))),
      );
      expect(
        const PrismSearchStyle(scopeStyle: PrismSegmentedStyle(trackHeight: 36))
            .merge(
              const PrismSearchStyle(scopeStyle: PrismSegmentedStyle(scale: 2)),
            ),
        const PrismSearchStyle(
          scopeStyle: PrismSegmentedStyle(trackHeight: 36, scale: 2),
        ),
      );
      expect(
        const PrismSearchToken(value: 1, label: 'One'),
        equals(const PrismSearchToken(value: 1, label: 'One')),
      );
      expect(
        const PrismSearchToken(value: 1, label: 'One').hashCode,
        equals(const PrismSearchToken(value: 1, label: 'One').hashCode),
      );
      expect(
        const PrismSearchToken(value: 1, label: 'One'),
        isNot(const PrismSearchToken(value: 2, label: 'One')),
      );
      expect(
        const PrismSearchScopes<int>(
          children: _scopes,
          selectedValue: 1,
          onValueChanged: _scoped,
        ),
        equals(
          const PrismSearchScopes<int>(
            children: _scopes,
            selectedValue: 1,
            onValueChanged: _scoped,
          ),
        ),
      );
      expect(
        const PrismTabBarStyle(height: 60, sizing: PrismTabBarSizing.fill),
        equals(
          const PrismTabBarStyle(height: 60, sizing: PrismTabBarSizing.fill),
        ),
      );
      expect(
        const PrismToolbarStyle(spacing: 12, groupSpacing: 10),
        equals(const PrismToolbarStyle(spacing: 12, groupSpacing: 10)),
      );
      expect(
        const PrismNavigationBarStyle(
          titleDisplayMode: PrismTitleDisplayMode.inline,
          minimizationSafeArea: PrismMinimizationSafeArea.disabled,
        ),
        equals(
          const PrismNavigationBarStyle(
            titleDisplayMode: PrismTitleDisplayMode.inline,
            minimizationSafeArea: PrismMinimizationSafeArea.disabled,
          ),
        ),
      );
      expect(
        const PrismScaffoldStyle(tabBarMaxWidth: 420),
        equals(const PrismScaffoldStyle(tabBarMaxWidth: 420)),
      );
      expect(
        const PrismTitleStyle(avatarSize: 60),
        equals(const PrismTitleStyle(avatarSize: 60)),
      );
      expect(
        const PrismTransitionStyle(contentBlur: 2),
        equals(const PrismTransitionStyle(contentBlur: 2)),
      );
      expect(
        const PrismScrollEdgeStyle(sigma: 4, hairline: true),
        equals(const PrismScrollEdgeStyle(sigma: 4, hairline: true)),
      );
      expect(
        const PrismScrollEdgeStyle(extent: 30),
        isNot(const PrismScrollEdgeStyle(endExtent: 30)),
      );
      expect(
        const PrismScrollEdgeStyle(
          extent: 30,
          plateau: .5,
        ).merge(const PrismScrollEdgeStyle(endExtent: 20, plateau: 0)),
        const PrismScrollEdgeStyle(extent: 30, endExtent: 20, plateau: 0),
      );
      expect(const PrismBadge.count(42), equals(const PrismBadge.count(42)));
      expect(PrismColors.dark, equals(PrismColors.dark));
      expect(
        const PrismMenu(
          title: 'Actions',
          children: [PrismMenuAction<int>(title: 'Copy', value: 1)],
        ),
        equals(
          const PrismMenu(
            title: 'Actions',
            children: [PrismMenuAction<int>(title: 'Copy', value: 1)],
          ),
        ),
      );

      const a = PrismThemeData(
        tint: Color(0xFF007AFF),
        button: PrismButtonStyle(blur: 4),
        slider: PrismSliderStyle(trackHeight: 8),
      );
      const b = PrismThemeData(
        tint: Color(0xFF007AFF),
        button: PrismButtonStyle(blur: 4),
        slider: PrismSliderStyle(trackHeight: 8),
      );
      expect(a, equals(b));
      expect(a.hashCode, equals(b.hashCode));
      expect(a.merge(const PrismThemeData()), equals(a));
      expect(a.merge(null), same(a));
    },
  );

  test('PrismMotion merges each field and keeps an explicit zero', () {
    const travel = PrismSpring(response: Duration(milliseconds: 300));
    const base = PrismMotion(travel: travel, dragProjection: .2);
    expect(base.merge(null), same(base));
    expect(
      base.merge(const PrismMotion(pressScale: 1.05, dragProjection: 0)),
      const PrismMotion(travel: travel, pressScale: 1.05, dragProjection: 0),
    );
    expect(
      const PrismButtonStyle(motion: base)
          .merge(const PrismButtonStyle(motion: PrismMotion(pressScale: 1))),
      const PrismButtonStyle(
        motion: PrismMotion(travel: travel, pressScale: 1, dragProjection: .2),
      ),
    );
    expect(
      const PrismThemeData(motion: base)
          .merge(const PrismThemeData(motion: PrismMotion(pressScale: 1)))
          .motion,
      const PrismMotion(travel: travel, pressScale: 1, dragProjection: .2),
    );
  });

  testWidgets('PrismTheme does not rebuild descendants when data is equal', (
    tester,
  ) async {
    var builds = 0;
    final trigger = ValueNotifier<int>(0);
    addTearDown(trigger.dispose);

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ValueListenableBuilder<int>(
          valueListenable: trigger,
          builder: (context, value, child) => PrismTheme(
            data: const PrismThemeData(
              tint: Color(0xFF6155F5),
              button: PrismButtonStyle(blur: 3),
            ),
            child: child!,
          ),
          child: Builder(
            builder: (context) {
              PrismTheme.of(context);
              builds++;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    expect(builds, 1);
    trigger.value = 1;
    await tester.pump();
    expect(builds, 1);
  });
}

const _scopes = {1: Text('One'), 2: Text('Two')};

void _scoped(int _) {}
