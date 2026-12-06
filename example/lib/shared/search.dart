import 'package:liquid_prism/liquid_prism.dart';

/// The search field appearance shared by the showcase tabs.
const showcaseSearchStyle = PrismSearchStyle(
  restingInset: 0,
  focusSpring: PrismSpring(response: Duration(milliseconds: 220), bounce: 0),
  cancelSpring: PrismSpring(response: Duration(milliseconds: 260), bounce: 0),
);

final _accents = {
  RegExp('[àáâãäå]'): 'a',
  RegExp('[èéêë]'): 'e',
  RegExp('[ìíîï]'): 'i',
  RegExp('[òóôõöø]'): 'o',
  RegExp('[ùúûü]'): 'u',
  RegExp('[ýÿ]'): 'y',
  RegExp('ç'): 'c',
  RegExp('ñ'): 'n',
  RegExp('[\u0300-\u036f]'): '',
};
final _spaces = RegExp(r'\s+');

/// Folds case, common Latin accents and whitespace for showcase search.
String searchKey(String text) {
  var key = text.toLowerCase();
  for (final entry in _accents.entries) {
    key = key.replaceAll(entry.key, entry.value);
  }
  return key.trim().replaceAll(_spaces, ' ');
}
