import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart'
    show SystemChromeListener;

const _window = Size(360, 460);
const _windowPadding = EdgeInsets.only(top: 20);
const ValueKey<String> _inner = ValueKey('inner');
const ValueKey<String> _content = ValueKey('content');

const Map<String, Object> _report = {
  'supported': true,
  'verticalBarEdge': 'right',
  'horizontalSizeClass': 'regular',
  'occlusions': [
    [382.0, 0.0, 84.0, 120.0, 0.0, 0.0, 0.0, 0.0, 1.0],
  ],
};

void main() {
  late MockStreamHandlerEventSink events;

  Future<void> pump(
    WidgetTester tester, {
    required bool scoped,
    bool host = true,
    PrismSystemChromeData? data,
    ScrollController? controller,
    bool titled = true,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(466, 678)
      ..padding = const FakeViewPadding(right: 84, bottom: 34)
      ..viewPadding = const FakeViewPadding(right: 84, bottom: 34);
    addTearDown(tester.view.reset);
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(
        const MethodChannel('liquid_prism/menus'),
        (call) async => 'iOS 27.1',
      )
      ..setMockStreamHandler(
        SystemChromeListener.channel,
        MockStreamHandler.inline(
          onListen: (_, sink) => (events = sink).success(_report),
        ),
      );
    addTearDown(() {
      unawaited(SystemChromeListener.instance.reset());
      messenger
        ..setMockMethodCallHandler(
          const MethodChannel('liquid_prism/menus'),
          null,
        )
        ..setMockStreamHandler(SystemChromeListener.channel, null);
    });
    unawaited(SystemChromeListener.instance.reset());
    final page = PrismScaffold(
      key: _inner,
      title: titled ? const Text('Library') : null,
      toolbar: [
        PrismToolbarItem(
          icon: const Icon(CupertinoIcons.square_arrow_up),
          label: 'Share',
          onPressed: () {},
        ),
      ],
      scrollController: controller,
      body: Builder(
        builder: (context) => ListView(
          controller: controller,
          padding: EdgeInsets.zero,
          children: [
            Padding(
              padding: MediaQuery.paddingOf(context),
              child: const SizedBox(key: _content, height: 2000),
            ),
          ],
        ),
      ),
    );
    final preview = Center(
      child: SizedBox.fromSize(
        size: _window,
        child: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: _window,
              padding: _windowPadding,
              viewPadding: _windowPadding,
              displayFeatures: const [],
            ),
            child: scoped
                ? PrismSystemChromeScope(data: data, child: page)
                : page,
          ),
        ),
      ),
    );
    await tester.pumpWidget(
      CupertinoApp(
        home: host
            ? PrismScaffold(title: const Text('Pages'), body: preview)
            : preview,
      ),
    );
    await tester.pump();
  }

  BuildContext content(WidgetTester tester) =>
      tester.element(find.byKey(_content));

  testWidgets(
    'a scoped scaffold lays out as a standalone window beside a rail',
    (tester) async {
      await pump(tester, scoped: true);
      expect(PrismSystemChrome.listenable.value?.hasVerticalBar, isTrue);
      final context = content(tester);
      expect(PrismScaffold.placementOf(context), PrismChromePlacement.bottom);
      expect(PrismScaffold.contentInsetsOf(context), _windowPadding);
      expect(PrismSystemChrome.of(context), isNull);
      final window = tester.getRect(find.byKey(_inner));
      final area = tester.getRect(find.byKey(_content));
      expect(area.left, window.left);
      expect(area.right, window.right);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets('without a scope the nested scaffold inherits the host rail', (
    tester,
  ) async {
    await pump(tester, scoped: false);
    final context = content(tester);
    expect(PrismScaffold.placementOf(context), PrismChromePlacement.rightRail);
    expect(PrismScaffold.contentInsetsOf(context).right, greaterThan(0));
    expect(
      tester.getRect(find.byKey(_content)).right,
      lessThan(tester.getRect(find.byKey(_inner)).right),
    );
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('a scope reports its own system chrome', (tester) async {
    const data = PrismSystemChromeData(verticalBarEdge: AxisDirection.left);
    await pump(tester, scoped: true, data: data);
    final context = content(tester);
    expect(PrismSystemChrome.of(context), data);
    expect(PrismScaffold.placementOf(context), PrismChromePlacement.leftRail);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('a scoped scaffold leaves the status bar style to the host', (
    tester,
  ) async {
    final region = find.descendant(
      of: find.byKey(_inner),
      matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
    );
    await pump(tester, scoped: false, host: false);
    expect(region, findsOneWidget);
    await pump(tester, scoped: true, host: false);
    expect(region, findsNothing);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('a scoped scaffold ignores the device island', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await pump(
      tester,
      scoped: true,
      host: false,
      controller: controller,
      titled: false,
    );
    controller.jumpTo(100);
    await tester.pumpAndSettle();
    final edge = find.descendant(
      of: find.byKey(_inner),
      matching: find.byType(PrismEdgeBlur),
    );
    final plain = tester.getRect(edge);
    events.success({
      ..._report,
      'island': [190.0, 11.0, 126.0, 37.0],
    });
    await tester.pump();
    await tester.pump();
    expect(tester.getRect(edge), plain);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
