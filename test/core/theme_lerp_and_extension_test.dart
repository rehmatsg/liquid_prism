import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:material_ui/material_ui.dart'
    show MaterialApp, Theme, ThemeData, ThemeMode;

void _expectLerpEdges<T>({
  required T a,
  required T b,
  required T? Function(T?, T?, double) lerp,
  bool discreteOnNull = false,
}) {
  expect(lerp(null, null, 0), isNull);
  expect(lerp(null, null, 0.5), isNull);
  expect(lerp(null, null, 1), isNull);
  expect(lerp(a, a, 0.5), same(a));
  expect(lerp(a, b, 0), same(a));
  expect(lerp(a, b, 1), same(b));
  expect(lerp(a, null, 0), same(a));
  expect(lerp(a, null, 1), isNull);
  expect(lerp(null, b, 0), isNull);
  expect(lerp(null, b, 1), same(b));
  if (discreteOnNull) {
    expect(lerp(a, null, 0.25), same(a));
    expect(lerp(a, null, 0.5), isNull);
    expect(lerp(null, b, 0.25), isNull);
    expect(lerp(null, b, 0.5), same(b));
  } else {
    expect(lerp(a, null, 0.5), isNotNull);
    expect(lerp(null, b, 0.5), isNotNull);
  }
  expect(lerp(a, b, -0.2), isNotNull);
  expect(lerp(a, b, 1.2), isNotNull);
}

void main() {
  group('core value lerp', () {
    test('PrismOptics.lerp interpolates all channels and handles nulls', () {
      const a = PrismOptics(
        edgeWidth: 10,
        refraction: 20,
        frost: 2,
        dispersion: 0.4,
        brightness: -0.2,
        tint: Color(0x00000000),
        saturation: 0.8,
        light: 0.5,
        reflection: 0.2,
        reflectionReach: 10,
        splay: 0.1,
      );
      const b = PrismOptics(
        edgeWidth: 30,
        refraction: 60,
        frost: 10,
        dispersion: 1.2,
        brightness: 0.4,
        tint: Color(0xFFFFFFFF),
        saturation: 1.6,
        light: 1.5,
        reflection: 1,
        reflectionReach: 50,
        splay: 0.9,
      );
      _expectLerpEdges(
        a: a,
        b: b,
        lerp: PrismOptics.lerp,
        discreteOnNull: true,
      );
      final mid = PrismOptics.lerp(a, b, 0.5)!;
      expect(mid.edgeWidth, closeTo(20, 1e-6));
      expect(mid.refraction, closeTo(40, 1e-6));
      expect(mid.frost, closeTo(6, 1e-6));
      expect(mid.dispersion, closeTo(0.8, 1e-6));
      expect(mid.brightness, closeTo(0.1, 1e-6));
      expect(mid.tint, Color.lerp(a.tint, b.tint, 0.5));
      expect(mid.saturation, closeTo(1.2, 1e-6));
      expect(mid.light, closeTo(1.0, 1e-6));
      expect(mid.reflection, closeTo(0.6, 1e-6));
      expect(mid.reflectionReach, closeTo(30, 1e-6));
      expect(mid.splay, closeTo(0.5, 1e-6));
    });

    test('PrismGlass.lerp and PrismShape.lerp interpolate smoothly', () {
      final glassA = PrismGlass.regular.tint(const Color(0xFF000000));
      final glassB = PrismGlass.clear
          .tint(const Color(0xFFFFFFFF))
          .interactive();
      _expectLerpEdges(
        a: glassA,
        b: glassB,
        lerp: PrismGlass.lerp,
        discreteOnNull: true,
      );
      final midGlass = PrismGlass.lerp(glassA, glassB, 0.5)!;
      expect(midGlass.variant, PrismGlassVariant.clear);
      expect(midGlass.isInteractive, isTrue);
      expect(
        midGlass.tintColor,
        Color.lerp(const Color(0xFF000000), const Color(0xFFFFFFFF), 0.5),
      );

      const shapeA = PrismShape.rect(cornerRadius: 8);
      const shapeB = PrismShape.rect(cornerRadius: 24);
      _expectLerpEdges(
        a: shapeA,
        b: shapeB,
        lerp: PrismShape.lerp,
        discreteOnNull: true,
      );
      expect(PrismShape.lerp(shapeA, shapeB, 0.5)!.radius, closeTo(16, 1e-6));
      expect(
        PrismShape.lerp(PrismShape.circle, PrismShape.ellipse, 0.25),
        PrismShape.circle,
      );
      expect(
        PrismShape.lerp(PrismShape.circle, PrismShape.ellipse, 0.75),
        PrismShape.ellipse,
      );
    });

    test('PrismSpring, PrismMotion, and PrismControlMotion lerp cleanly', () {
      const springA = PrismSpring(
        response: Duration(milliseconds: 200),
        bounce: 0.1,
      );
      const springB = PrismSpring(
        response: Duration(milliseconds: 600),
        bounce: 0.5,
      );
      _expectLerpEdges(
        a: springA,
        b: springB,
        lerp: PrismSpring.lerp,
        discreteOnNull: true,
      );
      final midSpring = PrismSpring.lerp(springA, springB, 0.5)!;
      expect(midSpring.response, const Duration(milliseconds: 400));
      expect(midSpring.bounce, closeTo(0.3, 1e-6));

      const physA = PrismSpring.physical(
        SpringDescription(mass: 1, stiffness: 100, damping: 10),
      );
      const physB = PrismSpring.physical(
        SpringDescription(mass: 3, stiffness: 300, damping: 30),
      );
      final midPhys = PrismSpring.lerp(physA, physB, 0.5)!;
      expect(midPhys.physics!.mass, closeTo(2, 1e-6));
      expect(midPhys.physics!.stiffness, closeTo(200, 1e-6));
      expect(midPhys.physics!.damping, closeTo(20, 1e-6));

      const motionA = PrismMotion(
        travel: springA,
        pressScale: 1,
        dragProjection: 0,
      );
      const motionB = PrismMotion(
        travel: springB,
        pressScale: 1.2,
        dragProjection: 0.3,
      );
      _expectLerpEdges(a: motionA, b: motionB, lerp: PrismMotion.lerp);
      final midMotion = PrismMotion.lerp(motionA, motionB, 0.5)!;
      expect(midMotion.pressScale, closeTo(1.1, 1e-6));
      expect(midMotion.dragProjection, closeTo(0.15, 1e-6));
      expect(midMotion.travel!.response, const Duration(milliseconds: 400));

      const controlA = PrismControlMotion(
        travel: springA,
        minimumLiftDuration: Duration(milliseconds: 100),
        velocityDecay: Duration(milliseconds: 40),
        flexStrength: 1,
        maxStretch: 0.1,
      );
      const controlB = PrismControlMotion(
        travel: springB,
        minimumLiftDuration: Duration(milliseconds: 300),
        velocityDecay: Duration(milliseconds: 120),
        flexStrength: 3,
        maxStretch: 0.5,
      );
      _expectLerpEdges(a: controlA, b: controlB, lerp: PrismControlMotion.lerp);
      final midControl = PrismControlMotion.lerp(controlA, controlB, 0.5)!;
      expect(midControl.minimumLiftDuration, const Duration(milliseconds: 200));
      expect(midControl.velocityDecay, const Duration(milliseconds: 80));
      expect(midControl.flexStrength, closeTo(2, 1e-6));
      expect(midControl.maxStretch, closeTo(0.3, 1e-6));
    });
  });

  group('lerp with one side unset', () {
    test('switches optics at the midpoint instead of starting from clear', () {
      const optics = PrismOptics(frost: 10);
      expect(PrismOptics.lerp(null, optics, 0.1), isNull);
      expect(PrismOptics.lerp(null, optics, 0.5), optics);
      expect(PrismOptics.lerp(optics, null, 0.4), optics);
      expect(PrismOptics.lerp(optics, null, 0.6), isNull);
      const themed = PrismThemeData(optics: optics);
      expect(const PrismThemeData().lerp(themed, 0.1).optics, isNull);
      expect(const PrismThemeData().lerp(themed, 0.5).optics, optics);
    });

    test('switches sizes at the midpoint instead of growing from zero', () {
      const capped = PrismButtonStyle(maximumSize: Size(300, 60));
      expect(
        PrismButtonStyle.lerp(
          const PrismButtonStyle(),
          capped,
          0.1,
        )!.maximumSize,
        isNull,
      );
      expect(
        PrismButtonStyle.lerp(
          const PrismButtonStyle(),
          capped,
          0.5,
        )!.maximumSize,
        const Size(300, 60),
      );
      const thumb = PrismSwitchStyle(thumbSize: Size(37, 24));
      expect(PrismSwitchStyle.lerp(null, thumb, 0.1)!.thumbSize, isNull);
      expect(
        PrismSwitchStyle.lerp(thumb, null, 0.4)!.thumbSize,
        thumb.thumbSize,
      );
    });

    test('switches insets at the midpoint instead of growing from zero', () {
      const padded = PrismButtonStyle(padding: EdgeInsets.all(12));
      expect(
        PrismButtonStyle.lerp(const PrismButtonStyle(), padded, 0.1)!.padding,
        isNull,
      );
      expect(
        PrismButtonStyle.lerp(const PrismButtonStyle(), padded, 0.5)!.padding,
        const EdgeInsets.all(12),
      );
    });

    test('switches colours at the midpoint instead of fading in', () {
      const red = Color(0xFFFF0000);
      const tinted = PrismThemeData(tint: red);
      expect(const PrismThemeData().lerp(tinted, 0.1).tint, isNull);
      expect(const PrismThemeData().lerp(tinted, 0.5).tint, red);
      expect(tinted.lerp(const PrismThemeData(), 0.4).tint, red);
    });

    test(
      'switches between a rounded rectangle and a capsule at the midpoint',
      () {
        const rounded = PrismShape.rect(cornerRadius: 16);
        expect(PrismShape.lerp(rounded, PrismShape.capsule, 0.1), rounded);
        expect(
          PrismShape.lerp(rounded, PrismShape.capsule, 0.5),
          PrismShape.capsule,
        );
        expect(
          PrismShape.lerp(PrismShape.capsule, rounded, 0.4),
          PrismShape.capsule,
        );
      },
    );
  });

  group('lerp under an overshooting curve', () {
    final below = Curves.easeInBack.transform(0.2);
    final above = Curves.easeOutBack.transform(0.7);

    test('keeps durations between their endpoints', () {
      expect(below, lessThan(0));
      expect(above, greaterThan(1));
      const quick = PrismSpring(response: Duration(milliseconds: 100));
      const slow = PrismSpring(response: Duration(milliseconds: 500));
      for (final t in [below, above]) {
        final spring = PrismSpring.lerp(quick, slow, t)!;
        expect(
          spring.response,
          greaterThanOrEqualTo(const Duration(milliseconds: 100)),
        );
        expect(
          spring.response,
          lessThanOrEqualTo(const Duration(milliseconds: 500)),
        );
        expect(spring.description.mass, greaterThan(0));
      }
      final tooltip = PrismTooltipStyle.lerp(
        const PrismTooltipStyle(waitDuration: Duration.zero),
        const PrismTooltipStyle(waitDuration: Duration(milliseconds: 500)),
        below,
      )!;
      expect(tooltip.waitDuration, Duration.zero);
    });

    test('keeps insets and sizes non-negative', () {
      final button = PrismButtonStyle.lerp(
        const PrismButtonStyle(
          padding: EdgeInsets.zero,
          minimumSize: Size.zero,
        ),
        const PrismButtonStyle(
          padding: EdgeInsets.all(8),
          minimumSize: Size(10, 10),
        ),
        below,
      )!;
      expect(button.padding, EdgeInsets.zero);
      expect(button.minimumSize, Size.zero);
      final title = PrismTitleStyle.lerp(
        const PrismTitleStyle(leadingPadding: EdgeInsetsDirectional.zero),
        const PrismTitleStyle(
          leadingPadding: EdgeInsetsDirectional.only(start: 8),
        ),
        below,
      )!;
      expect(title.leadingPadding, EdgeInsetsDirectional.zero);
    });

    testWidgets('a back-eased theme change keeps tooltip durations valid', (
      tester,
    ) async {
      Widget tree(Duration duration) => Directionality(
        textDirection: TextDirection.ltr,
        child: PrismAnimatedTheme(
          curve: Curves.easeInBack,
          data: PrismThemeData(
            tooltip: PrismTooltipStyle(
              waitDuration: duration,
              showDuration: duration,
            ),
          ),
          child: const PrismTooltip(
            message: 'Tip',
            child: SizedBox(width: 20, height: 20),
          ),
        ),
      );
      await tester.pumpWidget(tree(Duration.zero));
      await tester.pumpWidget(tree(const Duration(milliseconds: 500)));
      for (var frame = 0; frame < 10; frame++) {
        await tester.pump(const Duration(milliseconds: 20));
        expect(tester.takeException(), isNull);
      }
    });
  });

  test('lerp of equal but distinct values returns an equal value', () {
    PrismButtonStyle button(double size) => PrismButtonStyle(
      iconSize: size,
      padding: EdgeInsets.all(size),
      maximumSize: Size(size * 10, size * 2),
      foregroundColor: Color.fromARGB(255, size.round(), 0, 0),
      textStyle: TextStyle(fontSize: size),
      shape: PrismShape.rect(cornerRadius: size),
      optics: PrismOptics(frost: size / 4),
    );
    PrismTooltipStyle tooltip(int milliseconds) =>
        PrismTooltipStyle(waitDuration: Duration(milliseconds: milliseconds));
    PrismThemeData theme(double size) => PrismThemeData(
      tint: Color.fromARGB(255, 0, size.round(), 0),
      blur: size / 4,
      button: button(size),
      tooltip: tooltip(size.round()),
    );
    final a = theme(13);
    final b = theme(13);
    expect(a, isNot(same(b)));
    expect(a, b);
    for (final t in [0.1, 0.3, 0.5, 0.7]) {
      expect(a.lerp(b, t), a);
      expect(PrismButtonStyle.lerp(button(13), button(13), t), button(13));
      expect(PrismTooltipStyle.lerp(tooltip(13), tooltip(13), t), tooltip(13));
      final resized = PrismButtonStyle.lerp(
        button(13),
        button(13).copyWith(iconSize: 20),
        t,
      )!;
      expect(resized.copyWith(iconSize: 13), button(13));
    }
  });

  group('all 18 Prism*Style classes lerp', () {
    test('PrismLensStyle.lerp', () {
      const a = PrismLensStyle(
        blur: 2,
        shadowOpacity: 0.1,
        shadowBlur: 4,
        shadowOffset: Offset(0, 2),
        ringOpacity: 0.2,
        ringBlur: 2,
        ringWidth: 1,
        ringOffset: Offset(0, 1),
        rimWidth: 6,
        rimRefraction: 10,
        rimLight: 0.4,
        dispersion: 0.2,
        faceBlack: 0.1,
        minifyUnderlay: false,
      );
      const b = PrismLensStyle(
        blur: 10,
        shadowOpacity: 0.5,
        shadowBlur: 12,
        shadowOffset: Offset(0, 6),
        ringOpacity: 0.6,
        ringBlur: 6,
        ringWidth: 3,
        ringOffset: Offset(0, 3),
        rimWidth: 14,
        rimRefraction: 30,
        rimLight: 1.2,
        dispersion: 1,
        faceBlack: 0.5,
        minifyUnderlay: true,
      );
      _expectLerpEdges(a: a, b: b, lerp: PrismLensStyle.lerp);
      final mid = PrismLensStyle.lerp(a, b, 0.5)!;
      expect(mid.blur, closeTo(6, 1e-6));
      expect(mid.shadowOpacity, closeTo(0.3, 1e-6));
      expect(mid.shadowOffset, const Offset(0, 4));
      expect(mid.dispersion, closeTo(0.6, 1e-6));
      expect(mid.minifyUnderlay, isTrue);
    });

    test('PrismButtonStyle.lerp', () {
      const a = PrismButtonStyle(
        variant: PrismButtonVariant.regular,
        spacing: 4,
        alignment: Alignment.centerLeft,
        blur: 2,
        padding: EdgeInsets.all(8),
        minimumSize: Size(44, 44),
        maximumSize: Size(120, 60),
        iconSize: 16,
        foregroundColor: Color(0xFF000000),
        tintColor: Color(0xFF000000),
      );
      const b = PrismButtonStyle(
        variant: PrismButtonVariant.prominent,
        spacing: 12,
        alignment: Alignment.centerRight,
        blur: 10,
        padding: EdgeInsets.all(20),
        minimumSize: Size(64, 52),
        maximumSize: Size(200, 100),
        iconSize: 28,
        foregroundColor: Color(0xFFFFFFFF),
        tintColor: Color(0xFFFFFFFF),
      );
      _expectLerpEdges(a: a, b: b, lerp: PrismButtonStyle.lerp);
      final mid = PrismButtonStyle.lerp(a, b, 0.5)!;
      expect(mid.variant, PrismButtonVariant.prominent);
      expect(mid.spacing, closeTo(8, 1e-6));
      expect(mid.alignment, Alignment.center);
      expect(mid.blur, closeTo(6, 1e-6));
      expect(mid.padding, const EdgeInsets.all(14));
      expect(mid.minimumSize, const Size(54, 48));
      expect(mid.iconSize, closeTo(22, 1e-6));
      expect(
        mid.foregroundColor,
        Color.lerp(const Color(0xFF000000), const Color(0xFFFFFFFF), 0.5),
      );
    });

    test('PrismColorWellStyle.lerp', () {
      const a = PrismColorWellStyle(size: 24, ringWidth: 2, ringGap: 1);
      const b = PrismColorWellStyle(size: 40, ringWidth: 6, ringGap: 5);
      _expectLerpEdges(a: a, b: b, lerp: PrismColorWellStyle.lerp);
      final mid = PrismColorWellStyle.lerp(a, b, 0.5)!;
      expect(mid.size, closeTo(32, 1e-6));
      expect(mid.ringWidth, closeTo(4, 1e-6));
      expect(mid.ringGap, closeTo(3, 1e-6));
    });

    test('PrismFormStyle.lerp', () {
      const a = PrismFormStyle(
        backgroundColor: Color(0xFF000000),
        margin: EdgeInsets.all(10),
        cornerRadius: 12,
        rowMinHeight: 44,
        rowPadding: EdgeInsets.all(8),
        separatorColor: Color(0xFF000000),
        separatorInset: 10,
        showSeparators: false,
        sectionSpacing: 16,
      );
      const b = PrismFormStyle(
        backgroundColor: Color(0xFFFFFFFF),
        margin: EdgeInsets.all(30),
        cornerRadius: 28,
        rowMinHeight: 60,
        rowPadding: EdgeInsets.all(20),
        separatorColor: Color(0xFFFFFFFF),
        separatorInset: 30,
        showSeparators: true,
        sectionSpacing: 40,
      );
      _expectLerpEdges(a: a, b: b, lerp: PrismFormStyle.lerp);
      final mid = PrismFormStyle.lerp(a, b, 0.5)!;
      expect(mid.cornerRadius, closeTo(20, 1e-6));
      expect(mid.rowMinHeight, closeTo(52, 1e-6));
      expect(mid.margin, const EdgeInsets.all(20));
      expect(mid.showSeparators, isTrue);
    });

    test('PrismNavigationBarStyle.lerp', () {
      const a = PrismNavigationBarStyle(
        titleDisplayMode: PrismTitleDisplayMode.inline,
        controlRowHeight: 44,
        gutter: 12,
        controlGap: 8,
        contentSpacing: 4,
        largeTitleExtent: 40,
        revealExtent: 16,
        minimizationThreshold: 10,
        inlineTitleDelay: Duration(milliseconds: 20),
        largeTitleFadeDuration: Duration(milliseconds: 100),
        titleCapsule: PrismTitleStyle(avatarSize: 40),
      );
      const b = PrismNavigationBarStyle(
        titleDisplayMode: PrismTitleDisplayMode.large,
        controlRowHeight: 56,
        gutter: 24,
        controlGap: 16,
        contentSpacing: 12,
        largeTitleExtent: 64,
        revealExtent: 32,
        minimizationThreshold: 30,
        inlineTitleDelay: Duration(milliseconds: 80),
        largeTitleFadeDuration: Duration(milliseconds: 300),
        titleCapsule: PrismTitleStyle(avatarSize: 80),
      );
      _expectLerpEdges(a: a, b: b, lerp: PrismNavigationBarStyle.lerp);
      final mid = PrismNavigationBarStyle.lerp(a, b, 0.5)!;
      expect(mid.controlRowHeight, closeTo(50, 1e-6));
      expect(mid.gutter, closeTo(18, 1e-6));
      expect(mid.inlineTitleDelay, const Duration(milliseconds: 50));
      expect(mid.largeTitleFadeDuration, const Duration(milliseconds: 200));
      expect(mid.titleCapsule!.avatarSize, closeTo(60, 1e-6));
    });

    test('PrismScaffoldStyle.lerp', () {
      const a = PrismScaffoldStyle(
        tabBarAlignment: Alignment.bottomLeft,
        tabBarMargin: EdgeInsets.all(8),
        tabBarMaxWidth: 300,
        bottomBarAlignment: Alignment.bottomLeft,
        bottomBarMargin: EdgeInsets.all(4),
        bottomBarMaxWidth: 280,
        backgroundColor: Color(0xFF000000),
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        setsSystemOverlayStyle: false,
      );
      const b = PrismScaffoldStyle(
        tabBarAlignment: Alignment.bottomRight,
        tabBarMargin: EdgeInsets.all(24),
        tabBarMaxWidth: 500,
        bottomBarAlignment: Alignment.bottomRight,
        bottomBarMargin: EdgeInsets.all(16),
        bottomBarMaxWidth: 440,
        backgroundColor: Color(0xFFFFFFFF),
        systemOverlayStyle: SystemUiOverlayStyle.light,
        setsSystemOverlayStyle: true,
      );
      _expectLerpEdges(a: a, b: b, lerp: PrismScaffoldStyle.lerp);
      final mid = PrismScaffoldStyle.lerp(a, b, 0.5)!;
      expect(mid.tabBarAlignment, Alignment.bottomCenter);
      expect(mid.tabBarMaxWidth, closeTo(400, 1e-6));
      expect(mid.bottomBarMaxWidth, closeTo(360, 1e-6));
      expect(mid.setsSystemOverlayStyle, isTrue);
    });

    test('PrismScrollEdgeStyle.lerp', () {
      const a = PrismScrollEdgeStyle(
        variant: PrismScrollEdgeVariant.soft,
        sigma: 2,
        falloff: 40,
        extension: 20,
        floor: 0.1,
        fadeColor: Color(0xFF000000),
        fadeOpacity: 0.2,
        haze: 10,
        hazeOpacity: 0.2,
        hairline: false,
        revealExtent: 10,
        extent: 30,
        endExtent: 20,
        plateau: 0.1,
      );
      const b = PrismScrollEdgeStyle(
        variant: PrismScrollEdgeVariant.hard,
        sigma: 8,
        falloff: 100,
        extension: 60,
        floor: 0.5,
        fadeColor: Color(0xFFFFFFFF),
        fadeOpacity: 0.8,
        haze: 40,
        hazeOpacity: 0.8,
        hairline: true,
        revealExtent: 30,
        extent: 70,
        endExtent: 60,
        plateau: 0.5,
      );
      _expectLerpEdges(a: a, b: b, lerp: PrismScrollEdgeStyle.lerp);
      final mid = PrismScrollEdgeStyle.lerp(a, b, 0.5)!;
      expect(mid.sigma, closeTo(5, 1e-6));
      expect(mid.falloff, closeTo(70, 1e-6));
      expect(mid.plateau, closeTo(0.3, 1e-6));
      expect(mid.hairline, isTrue);
    });

    test('PrismSearchStyle.lerp', () {
      const a = PrismSearchStyle(
        height: 44,
        restingInset: 8,
        showCancelButton: false,
        iconSize: 16,
        clearWidth: 28,
        cancelWidth: 50,
        cancelSpacing: 6,
        blur: 2,
        scopeSpacing: 4,
        tokenColor: Color(0xFF000000),
        selectedTokenColor: Color(0xFF000000),
      );
      const b = PrismSearchStyle(
        height: 60,
        restingInset: 24,
        showCancelButton: true,
        iconSize: 24,
        clearWidth: 44,
        cancelWidth: 80,
        cancelSpacing: 14,
        blur: 10,
        scopeSpacing: 12,
        tokenColor: Color(0xFFFFFFFF),
        selectedTokenColor: Color(0xFFFFFFFF),
      );
      _expectLerpEdges(a: a, b: b, lerp: PrismSearchStyle.lerp);
      final mid = PrismSearchStyle.lerp(a, b, 0.5)!;
      expect(mid.height, closeTo(52, 1e-6));
      expect(mid.cancelWidth, closeTo(65, 1e-6));
      expect(mid.blur, closeTo(6, 1e-6));
    });

    test('PrismSegmentedStyle.lerp', () {
      const a = PrismSegmentedStyle(
        variant: PrismSegmentedVariant.plain,
        width: 200,
        scale: 1,
        hitHeight: 44,
        trackHeight: 32,
        thumbHeight: 28,
        selectionInset: 2,
        liftInset: Size(4, 2),
        contentRefraction: 10,
        contentDepth: 8,
      );
      const b = PrismSegmentedStyle(
        variant: PrismSegmentedVariant.glass,
        width: 300,
        scale: 1.5,
        hitHeight: 56,
        trackHeight: 40,
        thumbHeight: 36,
        selectionInset: 6,
        liftInset: Size(12, 6),
        contentRefraction: 30,
        contentDepth: 16,
      );
      _expectLerpEdges(a: a, b: b, lerp: PrismSegmentedStyle.lerp);
      final mid = PrismSegmentedStyle.lerp(a, b, 0.5)!;
      expect(mid.width, closeTo(250, 1e-6));
      expect(mid.hitHeight, closeTo(50, 1e-6));
      expect(mid.liftInset, const Size(8, 4));
      expect(mid.contentRefraction, closeTo(20, 1e-6));
    });

    test('PrismSliderStyle.lerp', () {
      const a = PrismSliderStyle(
        width: 200,
        scale: 1,
        hitHeight: 44,
        trackHeight: 4,
        thumbSize: Size(28, 20),
        heldScale: 1.2,
        activeColor: Color(0xFF000000),
        valueLabelSpacing: 4,
      );
      const b = PrismSliderStyle(
        width: 320,
        scale: 1.4,
        hitHeight: 56,
        trackHeight: 10,
        thumbSize: Size(40, 28),
        heldScale: 1.8,
        activeColor: Color(0xFFFFFFFF),
        valueLabelSpacing: 12,
      );
      _expectLerpEdges(a: a, b: b, lerp: PrismSliderStyle.lerp);
      final mid = PrismSliderStyle.lerp(a, b, 0.5)!;
      expect(mid.width, closeTo(260, 1e-6));
      expect(mid.thumbSize, const Size(34, 24));
      expect(mid.heldScale, closeTo(1.5, 1e-6));
    });

    test('PrismSwitchStyle.lerp', () {
      const a = PrismSwitchStyle(
        scale: 1,
        width: 50,
        trackHeight: 28,
        hitHeight: 44,
        inset: 2,
        thumbSize: Size(24, 24),
        liftedThumbSize: Size(34, 28),
        activeColor: Color(0xFF000000),
      );
      const b = PrismSwitchStyle(
        scale: 1.4,
        width: 70,
        trackHeight: 36,
        hitHeight: 56,
        inset: 6,
        thumbSize: Size(32, 32),
        liftedThumbSize: Size(46, 36),
        activeColor: Color(0xFFFFFFFF),
      );
      _expectLerpEdges(a: a, b: b, lerp: PrismSwitchStyle.lerp);
      final mid = PrismSwitchStyle.lerp(a, b, 0.5)!;
      expect(mid.width, closeTo(60, 1e-6));
      expect(mid.thumbSize, const Size(28, 28));
      expect(mid.liftedThumbSize, const Size(40, 32));
    });

    test('PrismTabBarStyle.lerp', () {
      const a = PrismTabBarStyle(
        blur: 2,
        height: 48,
        iconSize: 20,
        selectionBlur: 1,
        minimumTabWidth: 50,
        labelPadding: 4,
        contentRefraction: 10,
        contentDepth: 8,
        rimRefraction: 0.4,
        selectedColor: Color(0xFF000000),
      );
      const b = PrismTabBarStyle(
        blur: 10,
        height: 68,
        iconSize: 28,
        selectionBlur: 9,
        minimumTabWidth: 90,
        labelPadding: 12,
        contentRefraction: 30,
        contentDepth: 16,
        rimRefraction: 1.6,
        selectedColor: Color(0xFFFFFFFF),
      );
      _expectLerpEdges(a: a, b: b, lerp: PrismTabBarStyle.lerp);
      final mid = PrismTabBarStyle.lerp(a, b, 0.5)!;
      expect(mid.height, closeTo(58, 1e-6));
      expect(mid.selectionBlur, closeTo(5, 1e-6));
      expect(mid.rimRefraction, closeTo(1.0, 1e-6));
    });

    test('PrismTextFieldStyle.lerp', () {
      const a = PrismTextFieldStyle(
        plain: false,
        height: 40,
        padding: EdgeInsets.all(8),
        cursorColor: Color(0xFF000000),
        blur: 2,
      );
      const b = PrismTextFieldStyle(
        plain: true,
        height: 56,
        padding: EdgeInsets.all(16),
        cursorColor: Color(0xFFFFFFFF),
        blur: 10,
      );
      _expectLerpEdges(a: a, b: b, lerp: PrismTextFieldStyle.lerp);
      final mid = PrismTextFieldStyle.lerp(a, b, 0.5)!;
      expect(mid.height, closeTo(48, 1e-6));
      expect(mid.padding, const EdgeInsets.all(12));
      expect(mid.blur, closeTo(6, 1e-6));
    });

    test('PrismTitleStyle.lerp', () {
      const a = PrismTitleStyle(
        avatarSize: 40,
        avatarOverlap: 4,
        leadingSize: 18,
        leadingCornerRadius: 4,
        leadingPadding: EdgeInsetsDirectional.fromSTEB(8, 8, 8, 8),
        padding: EdgeInsets.all(8),
        minHeight: 32,
      );
      const b = PrismTitleStyle(
        avatarSize: 80,
        avatarOverlap: 12,
        leadingSize: 26,
        leadingCornerRadius: 12,
        leadingPadding: EdgeInsetsDirectional.fromSTEB(16, 16, 16, 16),
        padding: EdgeInsets.all(16),
        minHeight: 48,
      );
      _expectLerpEdges(a: a, b: b, lerp: PrismTitleStyle.lerp);
      final mid = PrismTitleStyle.lerp(a, b, 0.5)!;
      expect(mid.avatarSize, closeTo(60, 1e-6));
      expect(
        mid.leadingPadding,
        const EdgeInsetsDirectional.fromSTEB(12, 12, 12, 12),
      );
      expect(mid.minHeight, closeTo(40, 1e-6));
    });

    test('PrismToolbarStyle.lerp', () {
      const a = PrismToolbarStyle(
        size: PrismToolbarSize.navigation,
        height: 44,
        inset: 4,
        spacing: 2,
        iconSize: 18,
        blur: 2,
        groupSpacing: 8,
        backIconShift: 1,
        foregroundColor: Color(0xFF000000),
      );
      const b = PrismToolbarStyle(
        size: PrismToolbarSize.bottom,
        height: 56,
        inset: 10,
        spacing: 10,
        iconSize: 26,
        blur: 10,
        groupSpacing: 16,
        backIconShift: 5,
        foregroundColor: Color(0xFFFFFFFF),
      );
      _expectLerpEdges(a: a, b: b, lerp: PrismToolbarStyle.lerp);
      final mid = PrismToolbarStyle.lerp(a, b, 0.5)!;
      expect(mid.height, closeTo(50, 1e-6));
      expect(mid.groupSpacing, closeTo(12, 1e-6));
      expect(mid.backIconShift, closeTo(3, 1e-6));
    });

    test('PrismToastStyle.lerp', () {
      const a = PrismToastStyle(
        layout: PrismToastLayout.list,
        spacing: 0,
        iconSize: 16,
        blur: 0,
      );
      const b = PrismToastStyle(
        layout: PrismToastLayout.stack,
        spacing: 12,
        iconSize: 22,
        blur: 12,
      );
      _expectLerpEdges(a: a, b: b, lerp: PrismToastStyle.lerp);
      final mid = const PrismThemeData(toast: a)
          .lerp(const PrismThemeData(toast: b), .5)
          .toast!;
      expect(mid.layout, PrismToastLayout.stack);
      expect(mid.iconSize, 19);
      expect(mid.spacing, 6);
      expect(PrismToastStyle.lerp(a, b, -1)!.spacing, 0);
      expect(PrismToastStyle.lerp(a, b, 2)!.blur, 12);
    });

    test('PrismTooltipStyle.lerp', () {
      const a = PrismTooltipStyle(
        blur: 2,
        padding: EdgeInsets.all(8),
        margin: 8,
        maxWidth: 200,
        offset: 4,
        preferBelow: false,
        waitDuration: Duration(milliseconds: 200),
        showDuration: Duration(milliseconds: 1000),
      );
      const b = PrismTooltipStyle(
        blur: 10,
        padding: EdgeInsets.all(16),
        margin: 20,
        maxWidth: 320,
        offset: 12,
        preferBelow: true,
        waitDuration: Duration(milliseconds: 800),
        showDuration: Duration(milliseconds: 2000),
      );
      _expectLerpEdges(a: a, b: b, lerp: PrismTooltipStyle.lerp);
      final mid = PrismTooltipStyle.lerp(a, b, 0.5)!;
      expect(mid.blur, closeTo(6, 1e-6));
      expect(mid.maxWidth, closeTo(260, 1e-6));
      expect(mid.waitDuration, const Duration(milliseconds: 500));
      expect(mid.showDuration, const Duration(milliseconds: 1500));
    });

    test('PrismTransitionStyle.lerp', () {
      const a = PrismTransitionStyle(
        contentBlur: 2,
        materializeScale: 1,
        matchedScale: 0.2,
        pulse: 0.1,
      );
      const b = PrismTransitionStyle(
        contentBlur: 8,
        materializeScale: 1.4,
        matchedScale: 0.6,
        pulse: 0.5,
      );
      _expectLerpEdges(a: a, b: b, lerp: PrismTransitionStyle.lerp);
      final mid = PrismTransitionStyle.lerp(a, b, 0.5)!;
      expect(mid.contentBlur, closeTo(5, 1e-6));
      expect(mid.materializeScale, closeTo(1.2, 1e-6));
      expect(mid.matchedScale, closeTo(0.4, 1e-6));
      expect(mid.pulse, closeTo(0.3, 1e-6));
    });
  });

  group('PrismThemeData ThemeExtension and lerp', () {
    test('lerp interpolates fields, nested styles, and handles edges', () {
      const a = PrismThemeData(
        brightness: Brightness.light,
        tint: Color(0xFF000000),
        foregroundColor: Color(0xFF000000),
        blur: 2,
        refraction: 10,
        glassTint: 0.2,
        optics: PrismOptics(frost: 2),
        button: PrismButtonStyle(iconSize: 16),
        slider: PrismSliderStyle(trackHeight: 4),
        colorWell: PrismColorWellStyle(size: 24),
      );
      const b = PrismThemeData(
        brightness: Brightness.dark,
        tint: Color(0xFFFFFFFF),
        foregroundColor: Color(0xFFFFFFFF),
        blur: 10,
        refraction: 50,
        glassTint: 0.8,
        optics: PrismOptics(frost: 10),
        button: PrismButtonStyle(iconSize: 24),
        slider: PrismSliderStyle(trackHeight: 12),
        colorWell: PrismColorWellStyle(size: 40),
      );
      expect(a.lerp(a, 0.5), same(a));
      expect(a.lerp(null, 0.5), same(a));
      expect(a.lerp(b, 0), same(a));
      expect(a.lerp(b, 1), same(b));
      final mid = a.lerp(b, 0.5);
      expect(mid.brightness, Brightness.dark);
      expect(
        mid.tint,
        Color.lerp(const Color(0xFF000000), const Color(0xFFFFFFFF), 0.5),
      );
      expect(mid.blur, closeTo(6, 1e-6));
      expect(mid.refraction, closeTo(30, 1e-6));
      expect(mid.glassTint, closeTo(0.5, 1e-6));
      expect(mid.optics!.frost, closeTo(6, 1e-6));
      expect(mid.button!.iconSize, closeTo(20, 1e-6));
      expect(mid.slider!.trackHeight, closeTo(8, 1e-6));
      expect(mid.colorWell!.size, closeTo(32, 1e-6));

      final themeA = ThemeData(extensions: const [a]);
      final themeB = ThemeData(extensions: const [b]);
      final lerped = ThemeData.lerp(themeA, themeB, 0.5);
      expect(lerped.extension<PrismThemeData>(), mid);
    });

    testWidgets('PrismTheme.maybeOf returns null when absent and data '
        'when provided via PrismTheme or ThemeData.extensions', (tester) async {
      PrismThemeData? found;
      final probe = Builder(
        builder: (context) {
          found = PrismTheme.maybeOf(context);
          return const SizedBox();
        },
      );

      await tester.pumpWidget(probe);
      expect(found, isNull);

      await tester.pumpWidget(CupertinoApp(home: probe));
      expect(found, isNull);

      await tester.pumpWidget(MaterialApp(home: probe));
      expect(found, isNull);

      const fromExtension = PrismThemeData(
        tint: Color(0xFF3366FF),
        blur: 6,
        glassTint: 0.4,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [fromExtension]),
          home: probe,
        ),
      );
      await tester.pumpAndSettle();
      expect(found, fromExtension);

      await tester.pumpWidget(
        CupertinoApp(
          home: Theme(
            data: ThemeData(extensions: const [fromExtension]),
            child: probe,
          ),
        ),
      );
      expect(found, fromExtension);

      const fromWidget = PrismThemeData(tint: Color(0xFFFF3366));
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [fromExtension]),
          home: PrismTheme(data: fromWidget, child: probe),
        ),
      );
      expect(found!.tint, const Color(0xFFFF3366));
      expect(found!.blur, 6);
      expect(found!.glassTint, 0.4);

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(extensions: const [fromExtension]),
          home: PrismTheme(inherit: false, data: fromWidget, child: probe),
        ),
      );
      expect(found!.tint, const Color(0xFFFF3366));
      expect(found!.blur, 6);
    });

    testWidgets(
      'the extension sits underneath PrismTheme in both tree shapes',
      (tester) async {
        PrismThemeData? found;
        final probe = Builder(
          builder: (context) {
            found = PrismTheme.of(context);
            return const SizedBox();
          },
        );
        const extension = PrismThemeData(
          tint: Color(0xFF3366FF),
          blur: 6,
          tooltip: PrismTooltipStyle(waitDuration: Duration(milliseconds: 40)),
        );
        const scoped = PrismThemeData(
          tint: Color(0xFFFF3366),
          tooltip: PrismTooltipStyle(showDuration: Duration(seconds: 3)),
        );
        void expectMerged() {
          expect(found!.tint, scoped.tint);
          expect(found!.blur, 6);
          expect(
            found!.tooltip,
            const PrismTooltipStyle(
              waitDuration: Duration(milliseconds: 40),
              showDuration: Duration(seconds: 3),
            ),
          );
        }

        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: const [extension]),
            home: PrismTheme(data: scoped, child: probe),
          ),
        );
        expectMerged();

        await tester.pumpWidget(
          PrismTheme(
            data: scoped,
            child: MaterialApp(
              theme: ThemeData(extensions: const [extension]),
              home: probe,
            ),
          ),
        );
        expectMerged();

        await tester.pumpWidget(
          PrismTheme(
            data: scoped,
            child: MaterialApp(
              theme: ThemeData(extensions: const [PrismThemeData(blur: 9)]),
              home: probe,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(found!.blur, 9);
        expect(found!.tint, scoped.tint);

        await tester.pumpWidget(
          Theme(
            data: ThemeData(extensions: const [extension]),
            child: CupertinoApp(home: probe),
          ),
        );
        expect(found, extension);
      },
    );

    testWidgets('a control reads its style from a ThemeData extension', (
      tester,
    ) async {
      const target = Key('target');
      Future<void> expectQuickTooltip(Widget app) async {
        await tester.pumpWidget(app);
        final finger = await tester.startGesture(
          tester.getCenter(find.byKey(target)),
        );
        await tester.pump(const Duration(milliseconds: 60));
        await tester.pump();
        expect(find.text('Tip'), findsOneWidget);
        await finger.up();
        await tester.pump(const Duration(seconds: 2));
        await tester.pumpAndSettle();
      }

      const tooltip = PrismTooltip(
        message: 'Tip',
        child: SizedBox(key: target, width: 40, height: 40),
      );
      final theme = ThemeData(
        extensions: const [
          PrismThemeData(
            tooltip: PrismTooltipStyle(
              waitDuration: Duration(milliseconds: 40),
            ),
          ),
        ],
      );
      await expectQuickTooltip(
        MaterialApp(
          theme: theme,
          home: const Center(child: tooltip),
        ),
      );
      await expectQuickTooltip(
        PrismTheme(
          data: const PrismThemeData(
            tooltip: PrismTooltipStyle(showDuration: Duration(seconds: 1)),
          ),
          child: MaterialApp(
            theme: theme,
            home: const Center(child: tooltip),
          ),
        ),
      );
    });

    testWidgets('MaterialApp ThemeMode transition lerps PrismThemeData', (
      tester,
    ) async {
      PrismThemeData? observed;
      Widget buildApp(ThemeMode mode) => MaterialApp(
        themeMode: mode,
        theme: ThemeData(
          extensions: const [
            PrismThemeData(tint: Color(0xFF000000), blur: 2, glassTint: 0.2),
          ],
        ),
        darkTheme: ThemeData(
          brightness: Brightness.dark,
          extensions: const [
            PrismThemeData(tint: Color(0xFFFFFFFF), blur: 10, glassTint: 0.8),
          ],
        ),
        home: Builder(
          builder: (context) {
            observed = PrismTheme.of(context);
            return const SizedBox();
          },
        ),
      );

      await tester.pumpWidget(buildApp(ThemeMode.light));
      expect(observed!.blur, 2);
      expect(observed!.glassTint, 0.2);

      await tester.pumpWidget(buildApp(ThemeMode.dark));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(observed!.blur, closeTo(6, 0.1));
      expect(observed!.glassTint, closeTo(0.5, 0.05));
      expect(
        observed!.tint,
        Color.lerp(const Color(0xFF000000), const Color(0xFFFFFFFF), 0.5),
      );

      await tester.pumpAndSettle();
      expect(observed!.blur, 10);
      expect(observed!.glassTint, 0.8);
    });

    testWidgets('PrismAnimatedTheme interpolates PrismThemeData over time', (
      tester,
    ) async {
      PrismThemeData? observed;
      var ended = 0;
      Widget buildTree(PrismThemeData data, {bool inherit = true}) =>
          Directionality(
            textDirection: TextDirection.ltr,
            child: PrismTheme(
              data: const PrismThemeData(refraction: 24),
              child: PrismAnimatedTheme(
                data: data,
                inherit: inherit,
                onEnd: () => ended++,
                child: Builder(
                  builder: (context) {
                    observed = PrismTheme.of(context);
                    return const SizedBox();
                  },
                ),
              ),
            ),
          );

      await tester.pumpWidget(
        buildTree(
          const PrismThemeData(
            tint: Color(0xFF000000),
            blur: 2,
            glassTint: 0.2,
          ),
        ),
      );
      expect(observed!.blur, 2);
      expect(observed!.refraction, 24);

      await tester.pumpWidget(
        buildTree(
          const PrismThemeData(
            tint: Color(0xFFFFFFFF),
            blur: 10,
            glassTint: 0.8,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(observed!.blur, closeTo(6, 0.1));
      expect(observed!.glassTint, closeTo(0.5, 0.05));
      expect(
        observed!.tint,
        Color.lerp(const Color(0xFF000000), const Color(0xFFFFFFFF), 0.5),
      );
      expect(observed!.refraction, 24);

      await tester.pumpAndSettle();
      expect(observed!.blur, 10);
      expect(observed!.glassTint, 0.8);
      expect(ended, 1);

      await tester.pumpWidget(
        buildTree(const PrismThemeData(blur: 4), inherit: false),
      );
      await tester.pumpAndSettle();
      expect(observed!.blur, 4);
      expect(observed!.refraction, isNull);
    });
  });
}
