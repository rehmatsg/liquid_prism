import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

Widget _app(Widget child, {PrismThemeData? theme}) => CupertinoApp(
  home: PrismTheme(
    data: theme ?? const PrismThemeData(),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: 360, child: child),
          const SizedBox(key: _outside, width: 100, height: 100),
        ],
      ),
    ),
  ),
);

const _outside = Key('outside');

TextEditingController _typed() {
  final controller = TextEditingController(text: 'Prism');
  addTearDown(controller.dispose);
  return controller;
}

void main() {
  testWidgets('a text form field forwards editor callbacks and labels', (
    tester,
  ) async {
    final focus = <bool>[];
    var taps = 0;
    var outside = 0;
    await tester.pumpWidget(
      _app(
        PrismTextFormField(
          controller: _typed(),
          autofocus: true,
          clearLabel: 'Erase',
          onTap: () => taps++,
          onTapOutside: (_) => outside++,
          onFocusChange: focus.add,
          keyboardAppearance: Brightness.dark,
          style: const PrismTextFieldStyle(showClearButton: true),
        ),
      ),
    );
    await tester.pump();
    expect(focus, [true]);
    expect(find.bySemanticsLabel('Erase'), findsOneWidget);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).keyboardAppearance,
      Brightness.dark,
    );

    await tester.tap(find.byType(EditableText));
    await tester.pump();
    expect(taps, 1);
    await tester.tapAt(tester.getCenter(find.byKey(_outside)));
    await tester.pump();
    expect(outside, 1);
  });

  testWidgets('a shared tap region group keeps taps inside the field', (
    tester,
  ) async {
    for (final form in [false, true]) {
      var outside = 0;
      await tester.pumpWidget(
        _app(
          Column(
            children: [
              if (form)
                PrismTextFormField(
                  autofocus: true,
                  groupId: #composer,
                  onTapOutside: (_) => outside++,
                )
              else
                PrismTextField(
                  autofocus: true,
                  groupId: #composer,
                  onTapOutside: (_) => outside++,
                ),
              const TapRegion(
                groupId: #composer,
                behavior: HitTestBehavior.opaque,
                child: SizedBox(key: Key('send'), width: 44, height: 44),
              ),
            ],
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('send')));
      await tester.pump();
      expect(outside, 0);
      await tester.tapAt(tester.getCenter(find.byKey(_outside)));
      await tester.pump();
      expect(outside, 1);
    }
  });

  testWidgets('a null context menu builder turns the selection menu off', (
    tester,
  ) async {
    EditableTextContextMenuBuilder? builder() => tester
        .widget<EditableText>(find.byType(EditableText))
        .contextMenuBuilder;
    await tester.pumpWidget(_app(const PrismTextField()));
    expect(builder(), isNotNull);
    await tester.pumpWidget(
      _app(const PrismTextField(contextMenuBuilder: null)),
    );
    expect(builder(), isNull);
    await tester.pumpWidget(_app(PrismTextFormField()));
    expect(builder(), isNotNull);
    await tester.pumpWidget(_app(PrismTextFormField(contextMenuBuilder: null)));
    expect(builder(), isNull);
  });

  testWidgets(
    'a text form field outside a section uses the theme error style',
    (tester) async {
      const themed = Color(0xFF123456);
      const local = Color(0xFF654321);
      Color? errorColor() =>
          tester.widget<Text>(find.text('Required')).style?.color;
      String? required(String? value) => 'Required';

      await tester.pumpWidget(
        _app(
          PrismTextFormField(
            validator: required,
            autovalidateMode: AutovalidateMode.always,
          ),
          theme: const PrismThemeData(
            form: PrismFormStyle(errorStyle: TextStyle(color: themed)),
          ),
        ),
      );
      expect(errorColor(), themed);

      await tester.pumpWidget(
        _app(
          PrismTextFormField(
            validator: required,
            autovalidateMode: AutovalidateMode.always,
            formStyle: const PrismFormStyle(
              errorStyle: TextStyle(color: local),
            ),
          ),
          theme: const PrismThemeData(
            form: PrismFormStyle(errorStyle: TextStyle(color: themed)),
          ),
        ),
      );
      expect(errorColor(), local);
    },
  );
}
