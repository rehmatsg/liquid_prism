import 'dart:async';
import 'dart:ui' show SemanticsAction;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart' show PrismPresence;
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

  test('presets compose local styles without sharing callbacks', () {
    const preset = PrismToastPreset(
      kind: PrismToastKind.pending,
      style: PrismToastStyle(blur: 4, shadow: true, iconSize: 20),
    );
    final samePreset = PrismToastPreset(kind: preset.kind, style: preset.style);
    expect(preset, samePreset);
    expect(preset.hashCode, samePreset.hashCode);
    expect(preset, isNot(PrismToastPreset.deleted));
    final first = preset(
      'Waiting',
      actionLabel: 'Cancel',
      onAction: () {},
      duration: null,
      style: const PrismToastStyle(blur: 0, shadow: false),
    );
    final second = preset('Queued');
    expect(first.kind, PrismToastKind.pending);
    expect(
      first.style,
      const PrismToastStyle(blur: 0, shadow: false, iconSize: 20),
    );
    expect(first.duration, isNull);
    expect(second.style, preset.style);
    expect(second.onAction, isNull);
    expect(second.duration, const Duration(seconds: 3));
  });

  testWidgets('status kinds resolve adaptive symbols and remain dismissible', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    final controller = _toasts(tester);
    final colors = PrismColors.of(tester.element(find.byKey(_body.key!)));
    final statuses = [
      (PrismToastKind.offline, CupertinoIcons.wifi_slash, colors.orange),
      (
        PrismToastKind.pending,
        CupertinoIcons.clock_fill,
        colors.secondaryLabel,
      ),
      (PrismToastKind.secure, CupertinoIcons.lock_shield_fill, colors.blue),
    ];
    for (final (kind, _, _) in statuses) {
      final message = PrismToast(kind.name, kind: kind);
      expect(message.dismissible, isTrue);
      controller.show(message);
    }
    await tester.pumpAndSettle();
    for (final (kind, icon, color) in statuses) {
      expect(IconTheme.of(tester.element(find.byIcon(icon))).color, color);
      expect(find.bySemanticsLabel(kind.name), findsOneWidget);
    }
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(controller.activeCount, 0);
  });

  testWidgets('preset actions reuse the capsule with localized labels', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    final controller = _toasts(tester);
    for (final (preset, icon) in [
      (PrismToastPreset.archived, CupertinoIcons.archivebox_fill),
      (PrismToastPreset.deleted, CupertinoIcons.trash_fill),
    ]) {
      final original = controller.show(
        preset(
          'Foto',
          actionLabel: 'Deshacer',
          onAction: () => controller.show(_persistent),
        ),
      );
      await tester.pumpAndSettle();
      final surface = tester.element(_glass('Foto'));
      expect(find.byIcon(icon), findsOneWidget);
      await tester.tap(find.text('Deshacer'));
      await tester.pumpAndSettle();
      expect(await original.closed, PrismToastClosedReason.action);
      expect(tester.element(_glass('Saved')), same(surface));
      controller.clear();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('offline updates to reconnected using the original handle', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    final controller = _toasts(tester);
    final handle = controller.show(
      const PrismToast('Offline', kind: PrismToastKind.offline, duration: null),
      id: 'connection',
    );
    await tester.pumpAndSettle();
    final glass = tester.element(_glass('Offline'));
    final online = controller.show(
      PrismToastPreset.reconnected('Back online'),
      id: 'connection',
    );
    await tester.pumpAndSettle();
    expect(online, same(handle));
    expect(tester.element(_glass('Back online')), same(glass));
    expect(find.byIcon(CupertinoIcons.wifi), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(await handle.closed, PrismToastClosedReason.timeout);
  });

  testWidgets('built-in decorations honor overrides and Reduce Motion', (
    tester,
  ) async {
    const tint = Color(0xff0b729e);
    await tester.pumpWidget(_app(reduceMotion: true));
    final controller = _toasts(tester)
      ..show(PrismToastPreset.copied('Copied'))
      ..show(
        PrismToastPreset.favorited(
          'Favorite',
          style: const PrismToastStyle(accentColor: tint),
        ),
      )
      ..show(PrismToastPreset.downloaded('Done'));
    await tester.pump();
    expect(find.byIcon(CupertinoIcons.doc_on_clipboard_fill), findsOneWidget);
    expect(
      IconTheme.of(tester.element(find.byIcon(CupertinoIcons.heart_fill)))
          .color,
      tint,
    );
    expect(find.byIcon(CupertinoIcons.arrow_down_circle_fill), findsNothing);
    expect(find.byIcon(CupertinoIcons.checkmark_circle_fill), findsOneWidget);
    controller.clear();
    await tester.pumpAndSettle();
  });

  testWidgets('download completion changes symbol without resizing', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    _toasts(tester).show(PrismToastPreset.downloaded('Done'));
    await tester.pump();
    expect(find.byIcon(CupertinoIcons.arrow_down_circle_fill), findsOneWidget);
    final size = tester.getSize(_glass('Done'));
    await tester.pumpAndSettle();
    expect(find.byIcon(CupertinoIcons.checkmark_circle_fill), findsOneWidget);
    expect(find.byIcon(CupertinoIcons.arrow_down_circle_fill), findsNothing);
    expect(tester.getSize(_glass('Done')), size);
  });

  test('custom content and update timing are part of value equality', () {
    Widget one(BuildContext context, PrismToastHandle handle) => _body;
    Widget two(BuildContext context, PrismToastHandle handle) => _body;
    final toast = PrismToast.custom('A', builder: one);
    final sameContent = PrismToast.custom('A', builder: one);
    expect(toast, sameContent);
    expect(toast.hashCode, sameContent.hashCode);
    expect(toast, isNot(PrismToast.custom('A', builder: two)));
    expect(toast, isNot(const PrismToast('A', duration: null)));
    const instant = PrismToastStyle(updateDuration: Duration.zero);
    final slow = instant.copyWith(updateDuration: const Duration(seconds: 1));
    expect(slow, isNot(instant));
    expect(slow.merge(instant), instant);
    expect(
      PrismToastStyle.lerp(instant, slow, .25)?.updateDuration,
      const Duration(milliseconds: 250),
    );
  });

  testWidgets('custom controls keep semantics and update their own capsule', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    final controller = _toasts(tester);
    final invite = controller.show(
      PrismToast.custom(
        'New invitation',
        builder: (context, handle) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            PrismButton(label: 'Decline', onPressed: handle.dismiss),
            PrismButton(
              label: 'Accept',
              onPressed: () => handle.update(_persistent),
            ),
          ],
        ),
      ),
      id: 'invite',
    );
    controller.show(const PrismToast('Next', duration: null), id: 'next');
    await tester.pumpAndSettle();
    final surface = tester.element(_glass('Decline'));
    expect(find.bySemanticsLabel('New invitation'), findsOneWidget);
    expect(find.bySemanticsLabel('Accept'), findsOneWidget);
    expect(find.bySemanticsLabel('Decline'), findsOneWidget);
    await tester.pump(const Duration(minutes: 1));
    await tester.tap(find.text('Accept'));
    await tester.pumpAndSettle();
    expect(tester.element(_glass('Saved')), same(surface));
    expect(controller.activeIds, ['invite', 'next']);
    invite.dismiss();
    await tester.pumpAndSettle();
    expect(await invite.closed, PrismToastClosedReason.removed);
    expect(controller.activeIds, ['next']);
  });

  testWidgets('custom timers wait for focus to leave the controls', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    final focus = FocusNode();
    addTearDown(focus.dispose);
    final handle = _toasts(tester).show(
      PrismToast.custom(
        'A request',
        duration: const Duration(seconds: 2),
        builder: (context, toast) => PrismButton(
          focusNode: focus,
          label: 'Dismiss',
          onPressed: toast.dismiss,
        ),
      ),
    );
    await tester.pumpAndSettle();
    focus.requestFocus();
    await tester.pumpAndSettle();
    expect(focus.hasFocus, isTrue);
    await tester.pump(const Duration(seconds: 4));
    expect(_toasts(tester).activeCount, 1);
    focus.unfocus();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(await handle.closed, PrismToastClosedReason.timeout);
  });

  testWidgets('accessible navigation protects custom buttons from timeout', (
    tester,
  ) async {
    await tester.pumpWidget(_app(accessible: true));
    final handle = _toasts(tester).show(
      PrismToast.custom(
        'New album',
        duration: const Duration(seconds: 1),
        builder: (context, toast) =>
            PrismButton(label: 'Close', onPressed: toast.dismiss),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 10));
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(await handle.closed, PrismToastClosedReason.removed);
  });

  testWidgets('zero update duration removes outgoing content immediately', (
    tester,
  ) async {
    const instant = PrismToastStyle(updateDuration: Duration.zero);
    await tester.pumpWidget(
      _app(style: const PrismToastStyle(updateDuration: Duration(seconds: 1))),
    );
    final handle = _toasts(tester)
        .show(const PrismToast('Before', style: instant));
    await tester.pumpAndSettle();
    final glass = tester.element(_glass('Before'));
    handle.update(const PrismToast('After', style: instant));
    await tester.pump();
    expect(find.text('Before'), findsNothing);
    expect(tester.element(_glass('After')), same(glass));
    handle.dismiss();
    await tester.pumpAndSettle();
  });

  testWidgets('queues in order and only times out the visible message', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(style: const PrismToastStyle(layout: PrismToastLayout.queue)),
    );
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
      expect(
        find.descendant(
          of: _glass('Starting'),
          matching: find.byType(RotationTransition),
        ),
        findsOneWidget,
      );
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

  testWidgets('an action hands its capsule to an immediate follow-up', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    final controller = _toasts(tester);
    late PrismToastHandle restored;
    final archived = controller.show(
      PrismToast(
        'Archived',
        actionLabel: 'Undo',
        onAction: () => restored = controller.show(_persistent),
      ),
    );
    await tester.pumpAndSettle();
    final glass = tester.element(_glass('Archived'));
    final center = tester.getCenter(_glass('Archived'));
    await tester.tap(find.text('Undo'));
    await tester.pump();
    expect(await archived.closed, PrismToastClosedReason.action);
    expect(controller.activeCount, 1);
    expect(tester.element(_glass('Saved')), same(glass));
    await tester.pump(const Duration(milliseconds: 80));
    expect(tester.getCenter(_glass('Saved')), center);
    expect(find.semantics.byLabel('Undo').evaluate(), isEmpty);
    expect(find.semantics.byLabel('Saved').evaluate(), hasLength(1));
    await tester.pumpAndSettle();
    restored.dismiss();
    await tester.pumpAndSettle();
    expect(await restored.closed, PrismToastClosedReason.removed);
  });

  testWidgets('acting during entry preserves the moving capsule', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    final controller = _toasts(tester);
    final original = controller.show(
      PrismToast(
        'Incoming',
        actionLabel: 'Undo',
        onAction: () => controller.show(_persistent),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 115));
    final surface = tester.element(_glass('Incoming'));
    await tester.tap(find.text('Undo'));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pumpAndSettle();
    expect(await original.closed, PrismToastClosedReason.action);
    expect(original.isActive, isFalse);
    original.update(const PrismToast('Late update'));
    await tester.pump();
    expect(tester.element(_glass('Saved')), same(surface));
  });

  for (final layout in [PrismToastLayout.list, PrismToastLayout.stack]) {
    testWidgets('Undo stays between its neighbors in ${layout.name}', (
      tester,
    ) async {
      await tester.pumpWidget(_app(style: PrismToastStyle(layout: layout)));
      final controller = _toasts(tester)
        ..show(const PrismToast('First', duration: null), id: 'first');
      final original = controller.show(
        PrismToast(
          'Archived',
          duration: null,
          actionLabel: 'Undo',
          onAction: () => controller.show(_persistent, id: 'restored'),
        ),
        id: 'archive',
      );
      controller.show(const PrismToast('Last', duration: null), id: 'last');
      await tester.pumpAndSettle();
      if (layout == PrismToastLayout.stack) {
        await tester.tapAt(
          tester.getRect(_glass('Last')).topCenter.translate(0, -4),
        );
        await tester.pumpAndSettle();
      }
      final surface = tester.element(_glass('Archived'));
      final before = [
        for (final text in ['First', 'Archived', 'Last'])
          tester.getCenter(_glass(text)),
      ];
      await tester.tap(find.text('Undo'));
      await tester.pump();
      expect(controller.activeIds, ['first', 'restored', 'last']);
      expect(await original.closed, PrismToastClosedReason.action);
      for (final ms in [0, 90, 250]) {
        await tester.pump(Duration(milliseconds: ms));
        expect(tester.element(_glass('Saved')), same(surface));
        expect([
          for (final text in ['First', 'Saved', 'Last'])
            tester.getCenter(_glass(text)),
        ], before);
      }
    });
  }

  testWidgets('a follow-up consumes its slot once and respects placement', (
    tester,
  ) async {
    await tester.pumpWidget(_app(style: _top));
    final controller = _toasts(tester);
    controller.show(
      PrismToast(
        'Archived',
        actionLabel: 'Undo',
        onAction: () => controller
          ..show(
            const PrismToast('Restored', style: _top, duration: null),
            id: 'restored',
          )
          ..show(_persistent, id: 'extra'),
      ),
    );
    await tester.pumpAndSettle();
    final surface = tester.element(_glass('Archived'));
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(tester.element(_glass('Restored')), same(surface));
    expect(controller.activeIds, ['restored', 'extra']);
  });

  testWidgets('a follow-up waits its turn behind queued messages', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(style: const PrismToastStyle(layout: PrismToastLayout.queue)),
    );
    final controller = _toasts(tester);
    controller.show(
      PrismToast(
        'Archived',
        actionLabel: 'Undo',
        onAction: () => controller.show(_persistent),
      ),
    );
    final earlier = controller.show(
      const PrismToast('Earlier', duration: null),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Earlier'), findsOneWidget);
    expect(find.text('Saved'), findsNothing);
    earlier.dismiss();
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsOneWidget);
  });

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
    expect(bottom(), topOfBar() - 16);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    expect(bottom(), topOfBar() - 16);
    expect(topOfBar(), lessThan(iPhone.size.height - 300));
    await tester.pumpWidget(_app(resize: false));
    await tester.pumpAndSettle();
    expect(bottom(), iPhone.size.height - 300 - 16);
    tester.view.viewInsets = FakeViewPadding.zero;
    await tester.pumpAndSettle();
    expect(bottom(), iPhone.size.height - iPhone.padding.bottom - 16);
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
    await tester.dragFrom(
      tester.getCenter(find.text('Top')),
      const Offset(0, 100),
    );
    await tester.pumpAndSettle();
    expect(find.text('Top'), findsOneWidget);
    await tester.dragFrom(
      tester.getCenter(find.text('Top')),
      const Offset(0, -110),
    );
    await tester.pumpAndSettle();
    expect(await handle.closed, PrismToastClosedReason.dismissed);
    _toasts(tester).show(const PrismToast('Locked', dismissible: false));
    await tester.pumpAndSettle();
    await tester.dragFrom(
      tester.getCenter(find.text('Locked')),
      const Offset(0, 110),
    );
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
  testWidgets(
    'the newest message is nearest each edge with independent clocks',
    (tester) async {
      await tester.pumpWidget(_app());
      final controller = _toasts(tester);
      final first = controller.show(_persistent, id: 'first');
      controller
        ..show(
          const PrismToast('New', duration: Duration(seconds: 1)),
          id: 'new',
        )
        ..show(const PrismToast('Top', style: _top, duration: null))
        ..show(const PrismToast('Newest', style: _top, duration: null));
      await tester.pumpAndSettle();
      Rect rect(String name) => tester.getRect(_glass(name));
      expect(rect('Saved').height, 48);
      expect(rect('Saved').bottom + 8, rect('New').top);
      expect(rect('Newest').bottom + 8, rect('Top').top);
      expect(controller.activeCount, 4);
      expect(controller.activeIds, ['first', 'new']);
      final bottom = rect('New').bottom;
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(rect('Saved').bottom, bottom);
      expect(controller.activeIds, ['first']);
      controller.dismiss('first');
      await tester.pumpAndSettle();
      expect(await first.closed, PrismToastClosedReason.removed);
    },
  );

  testWidgets(
    'a stack expands from an exposed card without replaying its action',
    (tester) async {
      await tester.pumpWidget(
        _app(style: const PrismToastStyle(layout: PrismToastLayout.stack)),
      );
      final controller = _toasts(tester);
      var fired = false;
      controller
        ..show(
          PrismToast(
            'Behind',
            duration: null,
            actionLabel: 'Go',
            onAction: () => fired = true,
          ),
        )
        ..show(const PrismToast('Front', duration: null));
      await tester.pumpAndSettle();
      final front = tester.getRect(_glass('Front'));
      final behind = tester.getRect(_glass('Behind'));
      expect(behind.top, lessThan(front.top));
      expect(behind.bottom, greaterThan(front.top));
      await tester.tapAt(front.topCenter.translate(0, -4));
      await tester.pumpAndSettle();
      expect(tester.getRect(_glass('Behind')).bottom, front.top - 8);
      expect(fired, isFalse);
      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();
      expect(fired, isTrue);
    },
  );

  for (final top in [false, true]) {
    testWidgets('mixed sizes follow the ${top ? "top" : "bottom"} stack edge', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          reduceMotion: top,
          style: PrismToastStyle(
            layout: PrismToastLayout.stack,
            alignment: top ? Alignment.topRight : Alignment.bottomLeft,
          ),
        ),
      );
      final controller = _toasts(tester);
      final alignment = top ? Alignment.topLeft : Alignment.bottomRight;
      controller.show(
        PrismToast.custom(
          'Details',
          style: PrismToastStyle(
            alignment: alignment,
            margin: const EdgeInsets.all(28),
            padding: EdgeInsets.zero,
            shape: const PrismShape.rect(cornerRadius: 12),
          ),
          builder: (_, _) =>
              const SizedBox(width: 320, height: 156, child: Text('Wide')),
        ),
      );
      await tester.pumpAndSettle();
      final natural = tester.getRect(_glass('Wide'));
      final content = tester.element(find.text('Wide'));
      controller
        ..show(
          const PrismToast(
            'I',
            duration: null,
            style: PrismToastStyle(maxWidth: 80),
          ),
        )
        ..show(_persistent);
      await tester.pumpAndSettle();
      final front = tester.getRect(_glass('Saved'));
      expect(front.width, lessThan(natural.width));
      for (final (index, message) in ['I', 'Wide'].indexed) {
        final back = tester.getRect(_glass(message));
        expect(back.center.dx, closeTo(front.center.dx, .01));
        expect(back.height, closeTo(front.height, .01));
        expect(
          back.width,
          closeTo(front.width * (index == 0 ? .88 : .76), .01),
        );
        expect(
          tester.widget<PrismSurface>(_glass(message)).shape,
          PrismShape.capsule,
        );
        final exposed = top ? back.bottom - front.bottom : front.top - back.top;
        expect(exposed, closeTo(8 * (index + 1), .01));
      }
      expect(tester.getSize(find.text('Wide')), natural.size);
      await tester.tapAt(front.center);
      await tester.pumpAndSettle();
      final expanded = tester.getRect(_glass('Wide'));
      expect(expanded.size, natural.size);
      expect(expanded.left, natural.left);
      expect(tester.element(find.text('Wide')), same(content));
      expect(
        tester.widget<PrismSurface>(_glass('Wide')).shape,
        const PrismShape.rect(cornerRadius: 12),
      );
      expect(tester.getRect(_glass('I')).width, lessThanOrEqualTo(80));
      expect(tester.getRect(_glass('Saved')), front);
    });
  }

  testWidgets(
    'a covered toast eases into its inset without sliding past the margin',
    (tester) async {
      await tester.pumpWidget(
        _app(
          style: const PrismToastStyle(
            layout: PrismToastLayout.stack,
            alignment: Alignment.bottomLeft,
          ),
        ),
      );
      final controller = _toasts(tester)
        ..show(
          const PrismToast('Upload complete', title: 'Photos', duration: null),
        );
      await tester.pumpAndSettle();
      final back = _glass('Photos');
      final before = tester.getRect(back);
      controller.show(_persistent);
      await tester.pump();
      final target = tester.getSize(_glass('Saved')).width * .88;
      expect(tester.getRect(back), before);
      var width = before.width;
      for (var step = 1; step <= 10; step++) {
        await tester.pump(const Duration(milliseconds: 28));
        final rect = tester.getRect(back);
        expect(rect.left, greaterThanOrEqualTo(before.left - .01));
        expect(rect.width, inInclusiveRange(target - .01, width + .01));
        width = rect.width;
        if (step == 2) {
          expect(
            width,
            greaterThan(before.width - (before.width - target) * .2),
          );
        }
        expect(PrismPresence.of(tester.element(back)), 1);
        if (step == 5) {
          expect(
            PrismPresence.of(tester.element(_glass('Saved'))),
            greaterThan(.75),
          );
        }
      }
      expect(width, closeTo(target, .01));
      await tester.pumpAndSettle();
    },
  );

  testWidgets('a third toast cannot flash the glass during a resize', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(style: const PrismToastStyle(layout: PrismToastLayout.stack)),
    );
    final controller = _toasts(tester)..show(_persistent);
    await tester.pumpAndSettle();
    double presence() => PrismPresence.of(tester.element(_glass('Saved')));
    controller.show(const PrismToast('Waiting for connection', duration: null));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 185));
    expect(presence(), 1);
    controller.show(const PrismToast('Online', duration: null));
    await tester.pump();
    expect(presence(), 1);
    await tester.pump(const Duration(milliseconds: 60));
    expect(presence(), 1);
    await tester.tapAt(tester.getCenter(_glass('Online')));
    await tester.pumpAndSettle();
    expect(presence(), 1);
    expect(controller.activeCount, 3);
    expect(
      tester.getRect(_glass('Saved')).bottom,
      lessThan(tester.getRect(_glass('Waiting for connection')).top),
    );
  });

  testWidgets('a covered toast keeps its size and place while it fades out', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        style: const PrismToastStyle(
          layout: PrismToastLayout.stack,
          alignment: Alignment.bottomLeft,
        ),
      ),
    );
    final controller = _toasts(tester)
      ..show(
        const PrismToast('Upload complete', title: 'Photos', duration: null),
      )
      ..show(_persistent);
    await tester.pumpAndSettle();
    final back = _glass('Photos');
    final size = tester.getSize(back);
    final center = tester.getCenter(back);
    controller.clear();
    await tester.pump();
    controller.show(const PrismToast('Link copied', duration: null));
    for (var step = 0; step < 10; step++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (back.evaluate().isEmpty) break;
      expect(tester.getSize(back), size);
      expect(tester.getCenter(back).dx, center.dx);
    }
    await tester.pumpAndSettle();
    expect(controller.activeCount, 1);
  });

  testWidgets('an instant stack resizes its edges in one frame', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        style: const PrismToastStyle(
          layout: PrismToastLayout.stack,
          updateDuration: Duration.zero,
        ),
      ),
    );
    final controller = _toasts(tester)..show(_persistent);
    await tester.pumpAndSettle();
    controller.show(const PrismToast('Waiting for connection', duration: null));
    await tester.pump();
    final back = _glass('Saved');
    final target = tester.getSize(_glass('Waiting for connection')).width * .88;
    expect(tester.getSize(back).width, closeTo(target, .01));
    await tester.pump(const Duration(milliseconds: 140));
    expect(PrismPresence.of(tester.element(back)), 1);
    await tester.pumpAndSettle();
  });

  testWidgets('only two edges peek out and all five entries expand', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(style: const PrismToastStyle(layout: PrismToastLayout.stack)),
    );
    final controller = _toasts(tester);
    for (final message in ['One', 'Two', 'Three', 'Four', 'Five']) {
      controller.show(PrismToast(message, duration: null));
    }
    await tester.pumpAndSettle();
    final front = tester.getRect(_glass('Five'));
    expect(controller.activeCount, 5);
    expect(find.bySemanticsLabel('One'), findsNothing);
    expect(find.bySemanticsLabel('Two'), findsNothing);
    await tester.tapAt(front.topCenter.translate(0, -12));
    await tester.pumpAndSettle();
    var previous = front;
    for (final message in ['Four', 'Three', 'Two', 'One']) {
      final rect = tester.getRect(_glass(message));
      expect(rect.bottom, previous.top - 8);
      previous = rect;
    }
  });

  testWidgets('stack expansion yields to explicit taps and actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(style: const PrismToastStyle(layout: PrismToastLayout.stack)),
    );
    var taps = 0;
    var actions = 0;
    final controller = _toasts(tester)
      ..show(
        const PrismToast('Longer message', title: 'Earlier', duration: null),
      )
      ..show(
        PrismToast(
          'Front',
          duration: null,
          onTap: () => taps++,
          actionLabel: 'Undo',
          onAction: () {
            actions++;
          },
        ),
      );
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getCenter(find.text('Front')));
    await tester.pumpAndSettle();
    expect(taps, 1);
    final front = tester.getRect(_glass('Front'));
    expect(tester.getRect(_glass('Earlier')).top, closeTo(front.top - 8, .01));
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(actions, 1);
    expect(taps, 1);
    expect(controller.activeCount, 1);
    final current = tester.getRect(_glass('Earlier'));
    expect(current.bottom, front.bottom);
    expect(current.height, greaterThan(front.height));
  });

  testWidgets('overflow drops the oldest transient and protects progress', (
    tester,
  ) async {
    await tester.pumpWidget(_app(style: const PrismToastStyle(maxVisible: 2)));
    final controller = _toasts(tester)
      ..show(const PrismToast('Upload', progress: .25));
    final first = controller.show(const PrismToast('Old'));
    await tester.pumpAndSettle();
    controller.show(const PrismToast('New'));
    await tester.pumpAndSettle();
    expect(await first.closed, PrismToastClosedReason.overflow);
    expect(find.text('Old'), findsNothing);
    expect(find.text('Upload'), findsOneWidget);
    expect(find.text('New'), findsOneWidget);
    expect(controller.activeCount, 2);
  });

  testWidgets(
    'an edge drag tracks contact, resists inward and can be caught mid-return',
    (tester) async {
      await tester.pumpWidget(_app());
      final handle = _toasts(tester).show(_persistent);
      await tester.pumpAndSettle();
      Offset center() => tester.getCenter(_glass('Saved'));
      final start = center();
      final finger = await tester.startGesture(start);
      await finger.moveBy(const Offset(0, 10));
      await tester.pump();
      expect(center().dy, closeTo(start.dy + 10, .01));
      await finger.moveBy(const Offset(0, -40));
      await tester.pump();
      expect(center().dy, closeTo(start.dy - 15, .01));
      await finger.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 35));
      final caught = center();
      expect(caught.dy, greaterThan(start.dy - 15));
      final second = await tester.startGesture(caught);
      await tester.pump(const Duration(milliseconds: 200));
      expect(center(), caught);
      await second.moveBy(const Offset(0, 45));
      await tester.pump();
      expect(center().dy, closeTo(caught.dy + 45, .01));
      await second.up();
      await tester.pumpAndSettle();
      expect(await handle.closed, PrismToastClosedReason.dismissed);
    },
  );

  testWidgets('an entering toast can be caught and released without jumping', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    _toasts(tester).show(_persistent);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 70));
    final glass = _glass('Saved');
    final start = tester.getCenter(glass);
    final finger = await tester.startGesture(start);
    await tester.pump(const Duration(milliseconds: 180));
    expect(tester.getCenter(glass), start);
    await finger.moveBy(const Offset(0, -240));
    await tester.pump();
    expect(tester.getCenter(glass).dy, greaterThan(start.dy - 30));
    await finger.cancel();
    await tester.pumpAndSettle();
    expect(tester.getCenter(glass).dy, lessThan(start.dy));
  });

  testWidgets('tap, cancellation and action target are independent', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    var taps = 0;
    var actions = 0;
    final toast = PrismToast(
      'Archived',
      tapToDismiss: true,
      onTap: () => taps++,
      actionLabel: 'Undo',
      onAction: () => actions++,
    );
    final controller = _toasts(tester);
    final first = controller.show(toast);
    await tester.pumpAndSettle();
    final message = tester.getCenter(find.text('Archived'));
    final gesture = await tester.startGesture(message);
    await gesture.moveBy(const Offset(0, 40));
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(taps, 0);
    final hit = tester.getRect(find.byType(PrismButton));
    expect(hit.width, greaterThanOrEqualTo(64));
    expect(hit.height, greaterThanOrEqualTo(44));
    expect(tester.getRect(_glass('Archived')).height, 48);
    await tester.tapAt(hit.center);
    await tester.pumpAndSettle();
    expect(await first.closed, PrismToastClosedReason.action);
    expect(actions, 1);
    expect(taps, 0);
    final next = controller.show(toast);
    await tester.pumpAndSettle();
    await tester.tapAt(message);
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(await next.closed, PrismToastClosedReason.dismissed);
  });

  testWidgets('task survives a swipe then returns its typed value in place', (
    tester,
  ) async {
    await tester.pumpWidget(_app(reduceMotion: true));
    final controller = _toasts(tester);
    final task = Completer<int>();
    final result = controller.showTask(
      message: 'Sync',
      task: () => task.future,
      onSuccess: (count) => PrismToast('Synced $count'),
      onFailure: (_) => const PrismToast('Failed'),
    );
    await tester.pump();
    final surface = tester.element(_glass('Sync'));
    final gesture = await tester.startGesture(tester.getCenter(_glass('Sync')));
    await gesture.moveBy(const Offset(0, 100));
    await gesture.up();
    await tester.pump(const Duration(seconds: 12));
    expect(find.text('Sync'), findsOneWidget);
    task.complete(42);
    expect(await result, 42);
    await tester.pump();
    expect(tester.element(_glass('Synced 42')), same(surface));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(controller.activeCount, 0);
  });

  testWidgets(
    'failure preserves the error and stale results leave replacements alone',
    (tester) async {
      await tester.pumpWidget(_app(reduceMotion: true));
      final controller = _toasts(tester);
      final error = Exception('offline');
      final pending = Completer<int>();
      final task = controller.showTask(
        message: 'First',
        task: () => pending.future,
        id: 'sync',
        onSuccess: (_) => const PrismToast('Stale'),
        onFailure: (_) => const PrismToast('Unexpected'),
      );
      await tester.pump();
      await expectLater(
        controller.showTask<int>(
          message: 'Second',
          task: () => Future.error(error),
          id: 'sync',
          onSuccess: (_) => const PrismToast('Unexpected'),
          onFailure: (e) =>
              PrismToast(e.toString(), kind: PrismToastKind.error),
        ),
        throwsA(same(error)),
      );
      pending.complete(1);
      expect(await task, 1);
      await tester.pump();
      expect(find.text(error.toString()), findsOneWidget);
      expect(find.text('Stale'), findsNothing);
      expect(controller.activeCount, 1);
    },
  );

  testWidgets(
    'descendant clearances combine by maximum and retract on disposal',
    (tester) async {
      Future<void> show(double? inset) => tester.pumpWidget(
        CupertinoApp(
          home: PrismToastHost(
            child: PrismToastSafeArea(
              insets: const EdgeInsets.only(bottom: 60),
              child: inset == null
                  ? _body
                  : PrismToastSafeArea(
                      insets: EdgeInsets.only(bottom: inset),
                      child: _body,
                    ),
            ),
          ),
        ),
      );
      await show(100);
      _toasts(tester).show(_persistent);
      await tester.pumpAndSettle();
      double bottom() => tester.getRect(_glass('Saved')).bottom;
      final before = bottom();
      await show(125);
      await tester.pumpAndSettle();
      expect(bottom(), before - 25);
      await show(null);
      await tester.pumpAndSettle();
      expect(bottom(), before + 40);
    },
  );
  testWidgets('a short host defers messages and pauses their timeouts', (
    tester,
  ) async {
    Future<void> mount(double height) => tester.pumpWidget(
      CupertinoApp(
        home: Center(
          child: SizedBox(
            width: 320,
            height: height,
            child: const PrismToastHost(child: _body),
          ),
        ),
      ),
    );
    await mount(100);
    final controller = _toasts(tester)
      ..show(const PrismToast('First'), id: 'first')
      ..show(const PrismToast('Second', duration: null), id: 'second');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('First'), findsNothing);
    expect(find.bySemanticsLabel('Second'), findsOneWidget);
    await tester.pump(const Duration(seconds: 12));
    expect(controller.activeIds, ['first', 'second']);
    await mount(220);
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('First'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(controller.activeIds, ['second']);
  });

  testWidgets('reversing an outward drag before release keeps the toast', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    _toasts(tester).show(_persistent);
    await tester.pumpAndSettle();
    final start = tester.getCenter(_glass('Saved'));
    final finger = await tester.startGesture(start);
    for (final (index, distance) in [60, 54, 46, 38, 30].indexed) {
      await finger.moveTo(
        start.translate(0, distance.toDouble()),
        timeStamp: Duration(milliseconds: 200 + index * 10),
      );
    }
    await finger.up(timeStamp: const Duration(milliseconds: 241));
    await tester.pumpAndSettle();
    expect(tester.getCenter(_glass('Saved')), start);
  });

  testWidgets(
    'a short, quick outward flick dismisses below the drag threshold',
    (tester) async {
      await tester.pumpWidget(_app());
      final handle = _toasts(tester).show(_persistent);
      await tester.pumpAndSettle();
      final gesture = await tester.startGesture(
        tester.getCenter(_glass('Saved')),
      );
      for (var i = 1; i <= 4; i++) {
        await gesture.moveBy(
          const Offset(0, 4),
          timeStamp: Duration(milliseconds: 5 * i),
        );
      }
      await gesture.up(timeStamp: const Duration(milliseconds: 22));
      await tester.pumpAndSettle();
      expect(find.text('Saved'), findsNothing);
      expect(await handle.closed, PrismToastClosedReason.dismissed);
    },
  );

  testWidgets(
    'solid capsule adapts its label and reports status changes once',
    (tester) async {
      var haptics = 0;
      await tester.pumpWidget(
        _app(
          style: PrismToastStyle(
            backgroundColor: const Color(0xff171717),
            haptic: () => haptics++,
          ),
        ),
      );
      final handle = _toasts(tester)
          .show(const PrismToast('Archive', duration: Duration(seconds: 30)));
      await tester.pumpAndSettle();
      expect(_glass('Archive'), findsNothing);
      expect(
        tester.widget<Text>(find.text('Archive')).style!.color,
        const Color(0xffffffff),
      );
      expect(haptics, 1);
      handle.update(
        const PrismToast(
          'Archived',
          kind: PrismToastKind.success,
          duration: Duration(seconds: 30),
        ),
      );
      await tester.pumpAndSettle();
      expect(haptics, 2);
      await tester.pump(const Duration(seconds: 29));
      expect(find.text('Archived'), findsOneWidget);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Archived'), findsNothing);
      expect(await handle.closed, PrismToastClosedReason.timeout);
    },
  );
}
