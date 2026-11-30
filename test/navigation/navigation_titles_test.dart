import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/navigation_bar_titles.dart';

PrismNavigationTitles _titles(
  Widget title, {
  Widget? largeTitle,
  PrismTitleDisplayMode? mode,
  bool horizontalDuo = true,
}) => PrismNavigationTitles(
  title: title,
  largeTitle: largeTitle,
  style: PrismNavigationBarStyle(titleDisplayMode: mode),
  rail: false,
  horizontalDuo: horizontalDuo,
  customTitle: false,
);

void main() {
  const text = Text('Applications');
  const widget = SizedBox(width: 120, height: 32);

  test('the horizontal Duo bar expands a plain text title', () {
    final titles = _titles(text);
    expect(titles.expanded, same(text));
    expect(titles.inRow, same(text));
  });

  test('the horizontal Duo bar keeps a widget title in the control row', () {
    final titles = _titles(widget);
    expect(titles.expanded, isNull);
    expect(titles.largeInRow, isNull);
    expect(titles.inRow, same(widget));
  });

  test('a widget title still expands when asked to', () {
    expect(
      _titles(widget, mode: PrismTitleDisplayMode.large).expanded,
      same(widget),
    );
    expect(_titles(widget, largeTitle: text).expanded, same(text));
  });

  test('other horizontal bars keep a text title inline', () {
    expect(_titles(text, horizontalDuo: false).expanded, isNull);
  });
}
