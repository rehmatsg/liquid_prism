import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/rendering/glass_group.dart';
import 'package:liquid_prism/src/rendering/prism_transition.dart';
import 'package:liquid_prism/src/rendering/recipe.dart';
import 'package:liquid_prism/src/rendering/surface_render.dart';

void main() {
  late ui.FragmentProgram program;
  setUpAll(() async {
    program = await ui.FragmentProgram.fromAsset('shaders/glass.frag');
  });

  Widget glass({Widget? child, PrismGroupData? group}) {
    final recipe = PrismRecipe.resolve(
      PrismGlass.regular,
      ui.Brightness.light,
      PrismRole.surface,
      customOptics: false,
    );
    return SizedBox(
      width: 60,
      height: 40,
      child: PrismSurfaceRenderWidget(
        shader: program.fragmentShader(),
        style: recipe.optics(20),
        shape: PrismShape.capsule,
        recipe: recipe,
        frost: const [],
        bleed: 0,
        sizedLens: false,
        press: 0,
        held: PrismStretchTransform.identity,
        geometry: null,
        presence: null,
        group: group,
        pixelRatio: 1,
        child: child,
      ),
    );
  }

  Future<List<String>> reports(WidgetTester tester, Widget child) async {
    final messages = <String>[];
    final previous = FlutterError.onError;
    FlutterError.onError = (details) => messages.add(details.toString());
    try {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Transform.translate(
            offset: const Offset(-5000, 0),
            child: Center(child: child),
          ),
        ),
      );
      await tester.pump();
    } finally {
      FlutterError.onError = previous;
    }
    return messages;
  }

  final isolating = <String, (Type, Widget Function(Widget))>{
    'Opacity': (OpacityLayer, (child) => Opacity(opacity: .5, child: child)),
    'FadeTransition': (
      OpacityLayer,
      (child) => FadeTransition(
        opacity: const AlwaysStoppedAnimation(.5),
        child: child,
      ),
    ),
    'ShaderMask': (
      ShaderMaskLayer,
      (child) => ShaderMask(
        shaderCallback: (bounds) =>
            const LinearGradient(colors: [Color(0xFF000000), Color(0x00000000)])
                .createShader(bounds),
        child: child,
      ),
    ),
    'ColorFiltered': (
      ColorFilterLayer,
      (child) => ColorFiltered(
        colorFilter: const ColorFilter.mode(Color(0x80000000), BlendMode.srcIn),
        child: child,
      ),
    ),
    'ImageFiltered': (
      ImageFilterLayer,
      (child) => ImageFiltered(
        imageFilter: ui.ImageFilter.blur(sigmaX: 2, sigmaY: 2),
        child: child,
      ),
    ),
    'BackdropFilter': (
      BackdropFilterLayer,
      (child) => BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 2, sigmaY: 2),
        child: child,
      ),
    ),
    'a saveLayer ClipRect': (
      ClipRectLayer,
      (child) =>
          ClipRect(clipBehavior: Clip.antiAliasWithSaveLayer, child: child),
    ),
    'a saveLayer ClipRRect': (
      ClipRRectLayer,
      (child) => ClipRRect(
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAliasWithSaveLayer,
        child: child,
      ),
    ),
    'a saveLayer ClipRSuperellipse': (
      ClipRSuperellipseLayer,
      (child) => ClipRSuperellipse(
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAliasWithSaveLayer,
        child: child,
      ),
    ),
    'a saveLayer ClipPath': (
      ClipPathLayer,
      (child) => ClipPath(
        clipper: const ShapeBorderClipper(shape: StadiumBorder()),
        clipBehavior: Clip.antiAliasWithSaveLayer,
        child: child,
      ),
    ),
  };

  for (final MapEntry(key: name, value: (layer, wrap)) in isolating.entries) {
    testWidgets('glass under $name reports once in debug builds', (
      tester,
    ) async {
      final messages = await reports(tester, wrap(glass()));
      expect(messages, hasLength(1));
      expect(messages.single, contains('$layer'));
      expect(messages.single, contains('PrismVisibility'));
    });
  }

  final clear = <String, Widget Function(Widget)>{
    'a plain transform': (child) => Transform.scale(scale: .9, child: child),
    'a plain clip': (child) => ClipRect(child: child),
    'an antialiased clip': (child) =>
        ClipRRect(borderRadius: BorderRadius.circular(8), child: child),
    'a full opacity': (child) => Opacity(opacity: 1, child: child),
    'a presence fade': (child) =>
        PrismPresence(progress: const AlwaysStoppedAnimation(.5), child: child),
    'a surface content fade': (child) =>
        glass(child: PrismContentPresence(presence: .5, blur: 4, child: child)),
  };

  for (final MapEntry(key: name, value: wrap) in clear.entries) {
    testWidgets('glass under $name reports nothing', (tester) async {
      expect(await reports(tester, wrap(glass())), isEmpty);
    });
  }

  Future<void> quietly(Future<void> Function() pump) async {
    final previous = FlutterError.onError;
    FlutterError.onError = (_) {};
    try {
      await pump();
    } finally {
      FlutterError.onError = previous;
    }
  }

  Future<void> pumpOnScreen(WidgetTester tester, Widget child) =>
      quietly(() async {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Center(child: child),
          ),
        );
        await tester.pump();
      });

  Iterable<RenderPrismSurface> surfaces(WidgetTester tester) =>
      tester.renderObjectList<RenderPrismSurface>(
        find.byType(PrismSurfaceRenderWidget),
      );

  for (final MapEntry(key: name, value: (_, wrap)) in isolating.entries) {
    testWidgets('glass under $name draws its flat face, not the optical '
        'pass', (tester) async {
      await pumpOnScreen(tester, wrap(glass()));
      expect(surfaces(tester).single.debugIsolated, isTrue);
    });
  }

  for (final name in [
    'a plain transform',
    'a plain clip',
    'a full opacity',
    'a surface content fade',
  ]) {
    testWidgets('glass under $name keeps the optical pass', (tester) async {
      await pumpOnScreen(tester, clear[name]!(glass()));
      expect(
        surfaces(tester).every((surface) => !surface.debugIsolated),
        isTrue,
      );
    });
  }

  testWidgets('glass returns to the optical pass when the isolating ancestor '
      'goes', (tester) async {
    final opacity = ValueNotifier(.5);
    addTearDown(opacity.dispose);
    await pumpOnScreen(
      tester,
      ValueListenableBuilder(
        valueListenable: opacity,
        builder: (context, value, child) =>
            Opacity(opacity: value, child: child),
        child: glass(),
      ),
    );
    expect(surfaces(tester).single.debugIsolated, isTrue);
    opacity.value = 1;
    await quietly(tester.pump);
    expect(surfaces(tester).single.debugIsolated, isFalse);
  });

  testWidgets('a group under an isolating ancestor draws each member flat', (
    tester,
  ) async {
    await pumpOnScreen(
      tester,
      Opacity(
        opacity: .5,
        child: PrismGroup(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < 3; i++)
                Builder(
                  builder: (context) =>
                      glass(group: PrismGroupScope.of(context)),
                ),
            ],
          ),
        ),
      ),
    );
    final members = surfaces(tester).toList();
    expect(members, hasLength(3));
    expect(members.every((member) => member.debugIsolated), isTrue);
  });

  Widget page(Widget glass) => Stack(
    fit: StackFit.expand,
    children: [
      const ColoredBox(color: Color(0xFF204060)),
      Center(child: glass),
    ],
  );

  final backed = <String, Widget Function(Widget)>{
    'a fading page': (child) => Opacity(opacity: .5, child: page(child)),
    'a masked page': (child) => ShaderMask(
      shaderCallback: (bounds) =>
          const LinearGradient(colors: [Color(0xFFFFFFFF), Color(0x80FFFFFF)])
              .createShader(bounds),
      child: page(child),
    ),
    'a page in a filtered transform at rest': (child) => Transform.scale(
      scale: 1,
      filterQuality: FilterQuality.medium,
      child: page(child),
    ),
    'a sheet page in a filtered transform at rest': (child) => Padding(
      padding: const EdgeInsets.fromLTRB(8, 70, 8, 0),
      child: Transform.scale(
        scale: 1,
        filterQuality: FilterQuality.medium,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(38),
          child: page(child),
        ),
      ),
    ),
  };

  Future<void> pumpPage(WidgetTester tester, Widget child) => quietly(() async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(400, 800);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Directionality(textDirection: TextDirection.ltr, child: child),
    );
    await tester.pump();
  });

  for (final MapEntry(key: name, value: wrap) in backed.entries) {
    testWidgets('glass on $name keeps the optical pass', (tester) async {
      await pumpPage(tester, wrap(glass()));
      expect(surfaces(tester).single.debugIsolated, isFalse);
    });
  }

  final cutOff = <String, Widget Function(Widget)>{
    'a page scaled by a filtered transform': (child) => Transform.scale(
      scale: .92,
      alignment: Alignment.topCenter,
      filterQuality: FilterQuality.medium,
      child: page(child),
    ),
    'a fading panel smaller than the screen': (child) => Center(
      child: SizedBox(
        width: 300,
        height: 200,
        child: Opacity(opacity: .5, child: page(child)),
      ),
    ),
    'a fade around the glass on a page': (child) =>
        page(Opacity(opacity: .5, child: child)),
    'a fade inside a sheet page': (child) => Transform.scale(
      scale: 1,
      filterQuality: FilterQuality.medium,
      child: page(Opacity(opacity: .5, child: child)),
    ),
  };

  for (final MapEntry(key: name, value: wrap) in cutOff.entries) {
    testWidgets('glass under $name draws its flat face', (tester) async {
      await pumpPage(tester, wrap(glass()));
      expect(surfaces(tester).single.debugIsolated, isTrue);
    });
  }
}
