import 'dart:ui' show SemanticsAction;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold;

import '../support/navigation.dart';
import '../support/view.dart';

const _body = SizedBox.expand(key: Key('page'));
const _persistent = PrismToast('Saved', duration: null);
const _top = PrismToastStyle(alignment: Alignment.topCenter);

Finder _glass(String message) =>
    find.ancestor(of: find.text(message), matching: find.byType(PrismSurface));

PrismToastController _toasts(WidgetTester tester) =>
    PrismToastController.of(tester.element(find.byKey(_body.key!)));

Widget _app({
  PrismToastController? controller,
  bool accessible = false,
  bool reduceMotion = false,
  PrismToastStyle? style,
  Widget? bottomBar,
  bool resize = true,
}) => CupertinoApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(accessibleNavigation: accessible, reduceMotion: reduceMotion),
      child: PrismTheme(
        data: PrismThemeData(toast: style),
        child: PrismScaffold(
          toastController: controller,
          resizeToAvoidBottomInset: resize,
          bottomBar: bottomBar,
          body: _body,
        ),
      ),
    ),
  ),
);

void main() {
  test('toast and nested theme values merge, compare and hash by value', () {
    const theme = PrismThemeData(
      toast: PrismToastStyle(
        blur: 6,
        shadow: true,
        maxWidth: 280,
        textStyle: TextStyle(fontSize: 16),
        actionStyle: PrismButtonStyle(size: PrismControlSize.large),
      ),
    );
    const local = PrismToastStyle(
      blur: 0,
      shadow: false,
      textStyle: TextStyle(fontWeight: FontWeight.bold),
      actionStyle: PrismButtonStyle(spacing: 0),
    );
    final merged = theme.merge(const PrismThemeData(toast: local));
    final expected = theme.copyWith(
      toast: local.copyWith(
        maxWidth: 280,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        actionStyle: const PrismButtonStyle(
          size: PrismControlSize.large,
          spacing: 0,
        ),
      ),
    );
    expect(merged, expected);
    expect(merged.hashCode, expected.hashCode);
    expect(merged, isNot(theme));
    final a = PrismToast('A', style: merged.toast);
    final b = PrismToast('A', style: expected.toast);
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a, isNot(const PrismToast('B')));
  });

  testWidgets('queues in order and only times out the visible message', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    final toasts = _toasts(tester);
    final first = toasts.show(const PrismToast('First'));
    final second = toasts.show(const PrismToast('Second'), id: 'sync');
    final skipped = toasts.show(_persistent)..dismiss();
    expect(await skipped.closed, PrismToastClosedReason.removed);
    expect(toasts.show(const PrismToast('Latest'), id: 'sync'), same(second));
    await tester.pumpAndSettle();
    expect(find.text('First'), findsOneWidget);
    expect(find.text('Latest'), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(await first.closed, PrismToastClosedReason.timeout);
    expect(find.text('Latest'), findsOneWidget);
    first
      ..dismiss()
      ..update(_persistent);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(await second.closed, PrismToastClosedReason.timeout);
    expect(find.text('Latest'), findsNothing);
  });

  testWidgets(
    'updates loading and progress in place before starting a timeout',
    (tester) async {
      await tester.pumpWidget(_app(reduceMotion: true));
      final toasts = _toasts(tester);
      final handle = toasts.show(
        const PrismToast('Starting', kind: PrismToastKind.loading),
        id: 'upload',
      );
      await tester.pump();
      final surface = tester.element(_glass('Starting'));
      await tester.pump(const Duration(seconds: 10));
      expect(find.byType(CupertinoActivityIndicator), findsOneWidget);
      expect(
        toasts.show(const PrismToast('Uploading', progress: .4), id: 'upload'),
        same(handle),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 10));
      expect(tester.element(_glass('Uploading')), same(surface));
      expect(
        tester.getSemantics(find.bySemanticsLabel('Uploading')).value,
        '40%',
      );
      handle.update(const PrismToast('Uploaded', kind: PrismToastKind.success));
      await tester.pump();
      expect(find.byIcon(CupertinoIcons.checkmark_circle_fill), findsOneWidget);
      await tester.pump(const Duration(seconds: 2));
      handle.update(const PrismToast('All done'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('All done'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(await handle.closed, PrismToastClosedReason.timeout);
    },
  );

  testWidgets(
    'announces the message and gives Undo its own accessible action',
    (tester) async {
      await tester.pumpWidget(_app(accessible: true));
      var actions = 0;
      final handle = _toasts(tester).show(_persistent);
      await tester.pumpAndSettle();
      handle.update(
        PrismToast(
          'Moved to Trash',
          title: 'Photo deleted',
          actionLabel: 'Undo',
          onAction: () => actions++,
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 20));
      final message = tester.getSemantics(
        find.bySemanticsLabel('Photo deleted\nMoved to Trash'),
      );
      expect(message.flagsCollection.isLiveRegion, isTrue);
      expect(
        message.getSemanticsData().hasAction(SemanticsAction.dismiss),
        isTrue,
      );
      expect(
        tester
            .getSemantics(find.bySemanticsLabel('Undo'))
            .flagsCollection
            .isButton,
        isTrue,
      );
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(actions, 1);
      expect(await handle.closed, PrismToastClosedReason.action);
    },
  );

  testWidgets('clearing and detaching resolve every queued handle once', (
    tester,
  ) async {
    final controller = PrismToastController();
    expect(() => controller.show(_persistent), throwsStateError);
    await tester.pumpWidget(_app(controller: controller));
    expect(_toasts(tester), same(controller));
    final first = controller.show(_persistent);
    final second = controller.show(_persistent);
    controller.clear();
    await tester.pumpAndSettle();
    expect(await first.closed, PrismToastClosedReason.removed);
    expect(await second.closed, PrismToastClosedReason.removed);
    final active = controller.show(const PrismToast('Active'));
    final waiting = controller.show(_persistent);
    await tester.pumpAndSettle();
    await tester.pumpWidget(_app());
    expect(controller.isAttached, isFalse);
    expect(await active.closed, PrismToastClosedReason.detached);
    expect(await waiting.closed, PrismToastClosedReason.detached);
    active.update(_persistent);
    final last = _toasts(tester).show(_persistent);
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    expect(await last.closed, PrismToastClosedReason.detached);
  });

  testWidgets('uses actual bottom bar height and follows the keyboard', (
    tester,
  ) async {
    phone(tester);
    const bar = SizedBox(key: Key('bar'), height: 63, width: 150);
    await tester.pumpWidget(_app(bottomBar: bar));
    _toasts(tester).show(_persistent);
    await tester.pumpAndSettle();
    double bottom() => tester.getRect(_glass('Saved')).bottom;
    double topOfBar() => tester.getRect(find.byKey(bar.key!)).top;
    expect(bottom(), topOfBar() - 12);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(bottom(), topOfBar() - 12);
    expect(topOfBar(), lessThan(iPhone.size.height - 300));
    await tester.pumpWidget(_app(resize: false));
    await tester.pumpAndSettle();
    expect(bottom(), iPhone.size.height - 300 - 12);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    expect(bottom(), iPhone.size.height - iPhone.padding.bottom - 12);
  }, variant: iOS);

  testWidgets(
    'slivers keep their insets while toasts avoid tabs and accessories',
    (tester) async {
      phone(tester);
      const accessory = SizedBox.expand(key: Key('accessory'));
      await tester.pumpWidget(
        CupertinoApp(
          home: PrismScaffold(
            title: const Text('Collection'),
            tabBar: PrismTabBar(
              tabs: sizedTabs(),
              selectedIndex: 0,
              onSelected: (_) {},
            ),
            tabBarAccessory: accessory,
            slivers: rows(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final first = find.text('Row 0');
      final before = tester.getRect(first);
      final current = PrismToastController.of(tester.element(first))
          .show(_persistent);
      await tester.pumpAndSettle();
      expect(tester.getRect(first), before);
      expect(
        tester.getRect(_glass('Saved')).bottom,
        lessThan(tester.getRect(find.byKey(accessory.key!)).top),
      );
      current.update(const PrismToast('Top', style: _top));
      await tester.pumpAndSettle();
      expect(
        tester.getRect(_glass('Top')).top,
        greaterThan(tester.getRect(find.text('Collection')).bottom),
      );
    },
    variant: iOS,
  );

  testWidgets('honors directional placement, zero overrides and large text', (
    tester,
  ) async {
    phone(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const style = PrismToastStyle(
      alignment: AlignmentDirectional.topStart,
      maxWidth: 240,
      margin: EdgeInsets.zero,
      blur: 6,
      shadow: true,
      accentColor: Color(0xff00cc66),
      textStyle: TextStyle(fontSize: 17),
    );
    await tester.pumpWidget(
      const CupertinoApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: PrismTheme(
            data: PrismThemeData(toast: style),
            child: PrismScaffold(body: _body),
          ),
        ),
      ),
    );
    _toasts(tester).show(
      PrismToast(
        'Please reconnect to the network',
        kind: PrismToastKind.error,
        style: const PrismToastStyle(blur: 0, shadow: false),
        actionLabel: 'Retry',
        onAction: () {},
      ),
    );
    await tester.pumpAndSettle();
    final glass = _glass('Please reconnect to the network');
    final rect = tester.getRect(glass);
    expect(rect.width, 240);
    expect(rect.right, iPhone.size.width);
    expect(tester.widget<PrismSurface>(glass).blur, 0);
    expect(tester.widget<PrismSurface>(glass).shadow, isFalse);
    expect(
      tester.getRect(find.text('Retry')).top,
      greaterThan(
        tester.getRect(find.text('Please reconnect to the network')).bottom,
      ),
    );
    expect(
      IconTheme.of(
        tester.element(find.byIcon(CupertinoIcons.exclamationmark_circle_fill)),
      ).color,
      style.accentColor,
    );
  });

  testWidgets('swipes toward the edge and respects disabled dismissal', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    final handle = _toasts(tester)
        .show(const PrismToast('Top', duration: null, style: _top));
    await tester.pumpAndSettle();
    await tester.drag(find.text('Top'), const Offset(0, 100));
    await tester.pumpAndSettle();
    expect(find.text('Top'), findsOneWidget);
    await tester.drag(find.text('Top'), const Offset(0, -110));
    await tester.pumpAndSettle();
    expect(await handle.closed, PrismToastClosedReason.dismissed);
    _toasts(tester).show(const PrismToast('Locked', dismissible: false));
    await tester.pumpAndSettle();
    await tester.drag(find.text('Locked'), const Offset(0, 110));
    await tester.pumpAndSettle();
    expect(find.text('Locked'), findsOneWidget);
  });

  testWidgets(
    'a Material scaffold can host an independent queue without blocking taps',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: PrismToastHost(
              child: Center(
                child: PrismButton(label: 'Run', onPressed: () => taps++),
              ),
            ),
          ),
        ),
      );
      final button = find.text('Run');
      PrismToastController.of(tester.element(button)).show(_persistent);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(find.text('Saved'), findsOneWidget);
      expect(
        PrismToastController.maybeOf(tester.element(find.byType(Scaffold))),
        isNull,
      );
    },
  );

  testWidgets('a held action stays available until release', (tester) async {
    await tester.pumpWidget(_app());
    var actions = 0;
    final toast = _toasts(tester).show(
      PrismToast('Removed', actionLabel: 'Undo', onAction: () => actions++),
    );
    await tester.pumpAndSettle();
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Undo')),
    );
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Removed'), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(actions, 1);
    expect(await toast.closed, PrismToastClosedReason.action);
  });

  testWidgets('each scaffold owns its visible toast and queue', (tester) async {
    await tester.pumpWidget(
      const CupertinoApp(
        home: PrismScaffold(body: PrismScaffold(body: _body)),
      ),
    );
    final inner = _toasts(tester);
    final outer = PrismToastController.of(
      tester.element(find.byType(PrismScaffold).last),
    );
    expect(inner, isNot(same(outer)));
    inner.show(const PrismToast('Inner'));
    outer.show(const PrismToast('Outer'));
    await tester.pumpAndSettle();
    expect(find.text('Inner'), findsOneWidget);
    expect(find.text('Outer'), findsOneWidget);
    inner.clear();
    await tester.pumpAndSettle();
    expect(find.text('Inner'), findsNothing);
    expect(find.text('Outer'), findsOneWidget);
  });

  testWidgets(
    'top and bottom toasts stay in the content column beside a rail',
    (tester) async {
      window(tester, duo);
      await tester.pumpWidget(
        CupertinoApp(
          home: PrismScaffold(
            placement: PrismChromePlacement.rightRail,
            tabBar: PrismTabBar(
              tabs: sizedTabs(),
              selectedIndex: 0,
              onSelected: (_) {},
            ),
            body: _body,
          ),
        ),
      );
      final handle = _toasts(tester).show(_persistent);
      await tester.pumpAndSettle();
      final center = (duo.size.width - duo.padding.right) / 2;
      expect(tester.getCenter(_glass('Saved')).dx, center);
      handle.update(const PrismToast('Top', style: _top));
      await tester.pumpAndSettle();
      expect(tester.getCenter(_glass('Top')).dx, center);
    },
    variant: iOS,
  );

  testWidgets('follows an expanded search tab above the keyboard', (
    tester,
  ) async {
    phone(tester);
    var selected = 0;
    await tester.pumpWidget(
      CupertinoApp(
        home: StatefulBuilder(
          builder: (context, setState) => PrismScaffold(
            tabBarSearch: const PrismTabBarSearch(placeholder: 'Find'),
            tabBar: PrismTabBar(
              tabs: sizedTabs(search: true),
              selectedIndex: selected,
              onSelected: (index) => setState(() => selected = index),
            ),
            body: _body,
          ),
        ),
      ),
    );
    _toasts(tester).show(_persistent);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(searchTabKey));
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    await tester.pumpAndSettle();
    final field = tester.getRect(find.byKey(tabSearchFieldKey));
    expect(tester.getRect(_glass('Saved')).bottom, lessThan(field.top));
  }, variant: iOS);

  testWidgets('preserves a rich toast through a chrome wrapper change', (
    tester,
  ) async {
    Future<void> mount({required bool managesStatus}) => tester.pumpWidget(
      CupertinoApp(
        home: PrismScaffold(
          style: PrismScaffoldStyle(setsSystemOverlayStyle: managesStatus),
          body: _body,
        ),
      ),
    );
    await mount(managesStatus: true);
    final handle = _toasts(tester).show(
      const PrismToast(
        'Five unread messages',
        richMessage: Text('5 unread'),
        leading: SizedBox(width: 32, height: 32),
        duration: null,
      ),
    );
    await tester.pumpAndSettle();
    await mount(managesStatus: false);
    await tester.pumpAndSettle();
    expect(find.text('5 unread'), findsOneWidget);
    expect(find.bySemanticsLabel('Five unread messages'), findsOneWidget);
    handle.dismiss();
    await tester.pumpAndSettle();
    expect(await handle.closed, PrismToastClosedReason.removed);
  });

  testWidgets(
    'offstage timeouts pause but explicit dismissal still completes',
    (tester) async {
      Future<void> mount({required bool visible}) => tester.pumpWidget(
        CupertinoApp(
          home: TickerMode(
            enabled: visible,
            child: const PrismScaffold(body: _body),
          ),
        ),
      );
      await mount(visible: true);
      final controller = _toasts(tester);
      final toast = controller.show(const PrismToast('Waiting'));
      await tester.pumpAndSettle();
      await mount(visible: false);
      await tester.pump(const Duration(seconds: 8));
      expect(find.text('Waiting'), findsOneWidget);
      toast.dismiss();
      await tester.pumpAndSettle();
      expect(find.text('Waiting'), findsNothing);
      expect(await toast.closed, PrismToastClosedReason.removed);
      controller.show(const PrismToast('Resume'));
      await tester.pump(const Duration(seconds: 8));
      await mount(visible: true);
      await tester.pumpAndSettle();
      expect(find.text('Resume'), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Resume'), findsNothing);
    },
  );
}
