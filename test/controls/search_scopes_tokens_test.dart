import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

enum _Scope { all, people, files }

const Map<_Scope, Widget> _scopeLabels = {
  _Scope.all: Text('All'),
  _Scope.people: Text('People'),
  _Scope.files: Text('Files'),
};

const PrismSearchToken<String> _photos = PrismSearchToken(
  value: 'photos',
  label: 'Photos',
  icon: CupertinoIcons.photo,
);
const PrismSearchToken<String> _shared = PrismSearchToken(
  value: 'shared',
  label: 'Shared',
);

Widget _app(Widget field, {bool reduceMotion = false}) => CupertinoApp(
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: Center(child: SizedBox(width: 360, child: field)),
    ),
  ),
);

Finder _scope(String label) => find.descendant(
  of: find.byType(PrismSegmentedControl<_Scope>),
  matching: find.text(label),
);

void main() {
  group('scopes', () {
    testWidgets('appear while focused and report the chosen scope', (
      tester,
    ) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      var scope = _Scope.all;
      await tester.pumpWidget(
        _app(
          StatefulBuilder(
            builder: (context, setState) => PrismSearchField(
              focusNode: focus,
              scopes: PrismSearchScopes<_Scope>(
                label: 'Search scope',
                selectedValue: scope,
                onValueChanged: (value) => setState(() => scope = value),
                children: _scopeLabels,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(_scope('People'), findsNothing);
      final resting = tester.getSize(find.byType(PrismSearchField)).height;
      final editor = tester.state(find.byType(EditableText));

      focus.requestFocus();
      await tester.pumpAndSettle();
      expect(_scope('People'), findsOneWidget);
      expect(tester.state(find.byType(EditableText)), same(editor));
      expect(
        tester.getSize(find.byType(PrismSearchField)).height,
        resting + 12 + 44,
      );
      final bar = tester.widget<PrismSegmentedControl<_Scope>>(
        find.byType(PrismSegmentedControl<_Scope>),
      );
      expect(bar.style?.variant, PrismSegmentedVariant.glass);

      await tester.tap(_scope('People'));
      await tester.pumpAndSettle();
      expect(scope, _Scope.people);
      expect(focus.hasFocus, isTrue);

      focus.unfocus();
      await tester.pumpAndSettle();
      expect(_scope('People'), findsNothing);
      expect(tester.getSize(find.byType(PrismSearchField)).height, resting);
    });

    testWidgets('a pinned search keeps its scopes', (tester) async {
      await tester.pumpWidget(
        _app(
          PrismSearchField(
            style: const PrismSearchStyle(
              cancelVisibility: PrismSearchCancelVisibility.always,
            ),
            scopes: PrismSearchScopes<_Scope>(
              selectedValue: _Scope.files,
              onValueChanged: (_) {},
              children: _scopeLabels,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(_scope('Files'), findsOneWidget);
    });

    testWidgets('each scope is a selectable button', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        _app(
          PrismSearchField(
            autofocus: true,
            scopes: PrismSearchScopes<_Scope>(
              selectedValue: _Scope.people,
              onValueChanged: (_) {},
              children: _scopeLabels,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(_scope('People')),
        matchesSemantics(
          label: 'People',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          isInMutuallyExclusiveGroup: true,
          isEnabled: true,
          hasEnabledState: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });

    testWidgets('reduced motion shows scopes on the next frame', (
      tester,
    ) async {
      final focus = FocusNode();
      addTearDown(focus.dispose);
      await tester.pumpWidget(
        _app(
          PrismSearchField(
            focusNode: focus,
            scopes: PrismSearchScopes<_Scope>(
              selectedValue: _Scope.all,
              onValueChanged: (_) {},
              children: _scopeLabels,
            ),
          ),
          reduceMotion: true,
        ),
      );
      final resting = tester.getSize(find.byType(PrismSearchField)).height;
      focus.requestFocus();
      await tester.pump();
      await tester.pump();
      expect(
        tester.getSize(find.byType(PrismSearchField)).height,
        resting + 12 + 44,
      );
    });
  });

  group('tokens', () {
    testWidgets('render as chips before the text and hide the placeholder', (
      tester,
    ) async {
      final controller = PrismSearchController<String>(tokens: const [_photos]);
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(PrismSearchField(controller: controller)));
      final editor = tester.state(find.byType(EditableText));
      expect(find.text('Photos'), findsOneWidget);
      expect(find.text('Search'), findsNothing);
      expect(
        tester.getTopRight(find.text('Photos')).dx,
        lessThan(tester.getTopLeft(find.byType(EditableText)).dx),
      );

      controller.tokens = const [];
      await tester.pump();
      expect(find.text('Photos'), findsNothing);
      expect(find.text('Search'), findsOneWidget);
      expect(tester.state(find.byType(EditableText)), same(editor));
    });

    testWidgets(
      'backspace at the start selects, then deletes, the last token',
      (tester) async {
        final semantics = tester.ensureSemantics();
        final controller = PrismSearchController<String>(
          tokens: const [_photos, _shared],
        );
        addTearDown(controller.dispose);
        final removed = <PrismSearchToken<Object>>[];
        await tester.pumpWidget(
          _app(
            PrismSearchField(
              controller: controller,
              autofocus: true,
              onTokenRemoved: removed.add,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.getSemantics(find.text('Shared')),
          matchesSemantics(
            label: 'Shared',
            hasSelectedState: true,
            customActions: const [CustomSemanticsAction(label: 'Delete')],
          ),
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.pump();
        expect(controller.tokens, [_photos, _shared]);
        expect(removed, isEmpty);
        expect(
          tester.getSemantics(find.text('Shared')),
          matchesSemantics(
            label: 'Shared',
            isSelected: true,
            hasSelectedState: true,
            customActions: const [CustomSemanticsAction(label: 'Delete')],
          ),
        );

        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.pump();
        expect(controller.tokens, [_photos]);
        expect(removed, [_shared]);
        semantics.dispose();
      },
    );

    testWidgets('backspace after text edits the text, and typing deselects', (
      tester,
    ) async {
      final controller = PrismSearchController<String>(
        text: 'ab',
        tokens: const [_photos],
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(PrismSearchField(controller: controller, autofocus: true)),
      );
      await tester.pumpAndSettle();
      controller.selection = const TextSelection.collapsed(offset: 2);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(controller.text, 'a');
      expect(controller.tokens, [_photos]);

      controller.selection = const TextSelection.collapsed(offset: 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(controller.tokens, [_photos]);
      controller.value = const TextEditingValue(
        text: 'xa',
        selection: TextSelection.collapsed(offset: 1),
      );
      await tester.pump();
      controller.selection = const TextSelection.collapsed(offset: 0);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(controller.tokens, [_photos]);
    });

    testWidgets('the delete action removes a token', (tester) async {
      final semantics = tester.ensureSemantics();
      final controller = PrismSearchController<String>(
        tokens: const [_photos, _shared],
      );
      addTearDown(controller.dispose);
      final removed = <PrismSearchToken<Object>>[];
      await tester.pumpWidget(
        _app(
          PrismSearchField(controller: controller, onTokenRemoved: removed.add),
        ),
      );
      final node = tester.getSemantics(find.text('Photos'));
      final action = CustomSemanticsAction.getIdentifier(
        const CustomSemanticsAction(label: 'Delete'),
      );
      node.owner!.performAction(node.id, SemanticsAction.customAction, action);
      await tester.pump();
      expect(controller.tokens, [_shared]);
      expect(removed, [_photos]);
      semantics.dispose();
    });

    testWidgets('tapping a token selects it for deletion', (tester) async {
      final controller = PrismSearchController<String>(
        tokens: const [_photos, _shared],
      );
      addTearDown(controller.dispose);
      await tester.pumpWidget(_app(PrismSearchField(controller: controller)));
      await tester.tap(find.text('Photos'));
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(controller.tokens, [_shared]);
    });

    testWidgets('clear removes text and tokens', (tester) async {
      final controller = PrismSearchController<String>(
        text: 'beach',
        tokens: const [_photos],
      );
      addTearDown(controller.dispose);
      final removed = <PrismSearchToken<Object>>[];
      var cleared = 0;
      await tester.pumpWidget(
        _app(
          PrismSearchField(
            controller: controller,
            onTokenRemoved: removed.add,
            onCleared: () => cleared++,
          ),
        ),
      );
      await tester.tap(find.bySemanticsLabel('Clear'));
      await tester.pump();
      expect(controller.text, isEmpty);
      expect(controller.tokens, isEmpty);
      expect(removed, [_photos]);
      expect(cleared, 1);
    });

    testWidgets('a read-only field keeps its tokens', (tester) async {
      final controller = PrismSearchController<String>(tokens: const [_photos]);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(
          PrismSearchField(
            controller: controller,
            readOnly: true,
            autofocus: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
      await tester.pump();
      expect(controller.tokens, [_photos]);
    });
  });

  test('controller clear notifies once tokens go, even with no text', () {
    final controller = PrismSearchController<String>(tokens: const [_photos]);
    var notified = 0;
    controller
      ..addListener(() => notified++)
      ..clear();
    expect(controller.tokens, isEmpty);
    expect(notified, 1);
    controller.dispose();
  });
}
