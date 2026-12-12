import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'package:liquid_prism_example/features/components/demos/toasts_demo.dart';

import 'support.dart';

Future<void> _open(WidgetTester tester) async {
  useWindow(tester, phone, padding: const EdgeInsets.only(top: 62, bottom: 34));
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    await tester.pumpWidget(const SizedBox());
  });
  await tester.pumpWidget(const CupertinoApp(home: ToastsDemo()));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('connection and download actions update the current toast', (
    tester,
  ) async {
    await _open(tester);
    final example = find.text('Offline and reconnect');
    await tester.scrollUntilVisible(
      example,
      360,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(example);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reconnect'));
    await tester.pumpAndSettle();
    expect(find.text('Back online'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    final download = find.text('Resume a download');
    await tester.ensureVisible(download);
    await tester.pumpAndSettle();
    await tester.tap(download);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();
    expect(find.text('Photo downloaded'), findsOneWidget);
  });

  testWidgets('album invitation supports both custom buttons', (tester) async {
    await _open(tester);
    final invite = find.text('Album invitation with two actions');
    await tester.scrollUntilVisible(
      invite,
      360,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(invite);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.text('Join Lake Trip?'), findsNothing);
    await tester.tap(invite);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Join'));
    await tester.pumpAndSettle();
    expect(find.text('Joined Lake Trip'), findsOneWidget);
  });

  testWidgets('photo preview keeps the same live toast across backdrops', (
    tester,
  ) async {
    await _open(tester);
    await tester.tap(find.byIcon(CupertinoIcons.photo));
    await tester.pumpAndSettle();
    expect(find.byType(PageView), findsOneWidget);
    await tester.tap(find.byIcon(CupertinoIcons.bell_fill));
    await tester.pumpAndSettle();
    expect(find.text('Undo'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-320, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Restored to Library'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Show three'), findsOneWidget);
    expect(find.text('Restored to Library'), findsOneWidget);
  });

  testWidgets('custom text, Undo, and three independent messages', (
    tester,
  ) async {
    await _open(tester);
    await tester.enterText(find.byType(EditableText), 'Archived Lisbon');
    await tester.tap(find.text('Show toast'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Archived Lisbon'), findsWidgets);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('Restored to Library'), findsOneWidget);
    await tester.tap(find.text('Show three'));
    await tester.pumpAndSettle();
    expect(find.text('Link copied'), findsOneWidget);
    expect(find.text('Saved to Favorites'), findsOneWidget);
    expect(find.text('Photo archived'), findsOneWidget);
    expect(
      tester.getRect(find.text('Undo')).bottom,
      lessThan(tester.getRect(find.byType(PrismTabBar)).top),
    );
  });

  testWidgets('the Tasks tab can retry a failed sync', (tester) async {
    await _open(tester);
    await tester.tap(find.text('Tasks'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fail sync'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Syncing photos'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Sync failed'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('24 photos synced'), findsOneWidget);
  });
}
