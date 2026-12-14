import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';

const _barrels = [
  'lib/liquid_prism.dart',
  'lib/primitives.dart',
  'lib/testing.dart',
];

final _show = RegExp(r'show\s+([^;]+);', multiLine: true);
final _declaration = RegExp(r'\b(?:class|mixin|enum|extension\s+type)\s+(\w+)');
final _field = RegExp(
  r'(?:(?<=[;{}])|^)\s*((?:@\w+\s+)*)(static\s+)?(?:late\s+)?final\s+([^;=]+?)\s+\w+\s*(?:=[^;]*)?;',
);
final _style = RegExp(r'\bPrism\w*Style\b');

List<String> _exported(String path) => [
  for (final match in _show.allMatches(File(path).readAsStringSync()))
    ...match
        .group(1)!
        .split(',')
        .map((symbol) => symbol.trim())
        .where((symbol) => symbol.isNotEmpty),
];

Set<String> _allExported() => {for (final path in _barrels) ..._exported(path)};

Map<String, String> _declarations() {
  final members = <String, String>{};
  final sources = Directory('lib')
      .listSync(recursive: true)
      .whereType<File>()
      .where((file) => file.path.endsWith('.dart'));
  for (final file in sources) {
    final code = _code(file.readAsStringSync());
    for (final match in _declaration.allMatches(code)) {
      members[match.group(1)!] = _topLevelOf(
        code,
        code.indexOf('{', match.end),
      );
    }
  }
  return members;
}

String _topLevelOf(String code, int open) {
  final body = StringBuffer();
  var depth = 0;
  for (var i = open; i < code.length; i++) {
    final char = code[i];
    if (char == '{') {
      depth++;
      if (depth == 2) body.write('{');
    } else if (char == '}') {
      depth--;
      if (depth == 1) body.write('}');
      if (depth == 0) break;
    } else if (depth == 1) {
      body.write(char);
    }
  }
  return body.toString();
}

String _code(String source) {
  final code = StringBuffer();
  var i = 0;
  while (i < source.length) {
    if (source.startsWith('//', i)) {
      final end = source.indexOf('\n', i);
      if (end < 0) break;
      i = end;
    } else if (source.startsWith('/*', i)) {
      i = source.indexOf('*/', i) + 2;
    } else if (source[i] == "'" || source[i] == '"') {
      i = _skipString(source, i, raw: false);
      code.write("''");
    } else if (source[i] == 'r' &&
        i + 1 < source.length &&
        (source[i + 1] == "'" || source[i + 1] == '"') &&
        (i == 0 || !RegExp(r'\w').hasMatch(source[i - 1]))) {
      i = _skipString(source, i + 1, raw: true);
      code.write("''");
    } else {
      code.write(source[i]);
      i++;
    }
  }
  return code.toString();
}

int _skipString(String source, int start, {required bool raw}) {
  final triple = source[start] * 3;
  final quote = source.startsWith(triple, start) ? triple : source[start];
  var i = start + quote.length;
  while (i < source.length) {
    if (!raw && source[i] == r'\') {
      i += 2;
    } else if (source.startsWith(quote, i)) {
      return i + quote.length;
    } else if (!raw && source.startsWith(r'${', i)) {
      i = _skipInterpolation(source, i + 2);
    } else {
      i++;
    }
  }
  return i;
}

int _skipInterpolation(String source, int start) {
  var depth = 1;
  var i = start;
  while (i < source.length) {
    final char = source[i];
    if (char == "'" || char == '"') {
      i = _skipString(source, i, raw: false);
      continue;
    }
    if (char == '{') depth++;
    if (char == '}' && --depth == 0) return i + 1;
    i++;
  }
  return i;
}

Set<String> _fieldStyles(String members) => {
  for (final match in _field.allMatches(members))
    if (match.group(2) == null)
      for (final style in _style.allMatches(match.group(3)!)) style.group(0)!,
};

void main() {
  test('public barrels export only Prism-prefixed symbols', () {
    for (final path in _barrels) {
      final symbols = _exported(path);
      expect(symbols, isNotEmpty, reason: '$path should export symbols');
      for (final symbol in symbols) {
        expect(
          symbol.startsWith('Prism') || symbol == 'prismMenus',
          isTrue,
          reason: '$path exported non-Prism symbol: $symbol',
        );
      }
    }
  });

  test('every exported style is reachable from PrismThemeData', () {
    final declarations = _declarations();
    final reachable = <String>{};
    final pending = [..._fieldStyles(declarations['PrismThemeData']!)];
    while (pending.isNotEmpty) {
      final style = pending.removeLast();
      if (!reachable.add(style)) continue;
      pending.addAll(_fieldStyles(declarations[style] ?? ''));
    }
    final unreachable = {
      for (final symbol in _allExported())
        if (_style.hasMatch(symbol) && !reachable.contains(symbol)) symbol,
    };
    expect(
      unreachable,
      isEmpty,
      reason: 'Give each style a theme default through PrismThemeData.',
    );
  });

  test('PrismSurface public constructor exposes no internal parameters', () {
    final source = File('lib/src/rendering/surface.dart').readAsStringSync();
    final start = source.indexOf('class PrismSurface');
    final end = source.indexOf('class RawPrismSurface');
    expect(start, greaterThanOrEqualTo(0));
    expect(end, greaterThan(start));
    final block = source.substring(start, end);
    final constructor = RegExp(
      r'const (?:PrismSurface|new)\(\{([\s\S]*?)\}\)\s*(?::|;)',
    ).firstMatch(block);
    expect(constructor, isNotNull);
    final parameters = constructor!.group(1)!;
    for (final forbidden in const [
      'role',
      'lensRim',
      'underlay',
      'resting',
      'materialOptics',
      'disabledProminent',
    ]) {
      expect(
        RegExp(r'\b' + forbidden + r'\b').hasMatch(parameters),
        isFalse,
        reason: 'PrismSurface leaked internal field $forbidden',
      );
    }
  });

  test('main barrel exports PrismOptics, PrismLensStyle, and '
      'PrismVerticalBarBehavior while primitives keeps them', () {
    final mainSymbols = _exported('lib/liquid_prism.dart');
    final primitiveSymbols = _exported('lib/primitives.dart');
    for (final symbol in const [
      'PrismOptics',
      'PrismLensStyle',
      'PrismVerticalBarBehavior',
    ]) {
      expect(mainSymbols, contains(symbol));
      expect(primitiveSymbols, contains(symbol));
    }
    expect(PrismOptics.clear, isA<PrismOptics>());
    expect(const PrismLensStyle(), isA<PrismLensStyle>());
    expect(PrismVerticalBarBehavior.automatic, isA<PrismVerticalBarBehavior>());
  });

  test('main barrel exports PrismTabReselection while primitives keeps it', () {
    expect(_exported('lib/liquid_prism.dart'), contains('PrismTabReselection'));
    expect(_exported('lib/primitives.dart'), contains('PrismTabReselection'));
  });

  test('PrismSurface asserts blur is null or in [0, 12]', () {
    expect(const PrismSurface(blur: 0).blur, 0);
    expect(const PrismSurface(blur: 12).blur, 12);
    expect(() => PrismSurface(blur: -0.1), throwsAssertionError);
    expect(() => PrismSurface(blur: 12.1), throwsAssertionError);
  });

  testWidgets('PrismTooltip asserts non-negative style durations', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: PrismTooltip(
          message: 'Tip',
          style: PrismTooltipStyle(
            waitDuration: Duration.zero,
            showDuration: Duration.zero,
          ),
          child: SizedBox(width: 20, height: 20),
        ),
      ),
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: PrismTooltip(
          message: 'Tip',
          style: PrismTooltipStyle(waitDuration: Duration(milliseconds: -1)),
          child: SizedBox(width: 20, height: 20),
        ),
      ),
    );
    expect(tester.takeException(), isAssertionError);

    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: PrismTooltip(
          message: 'Tip',
          style: PrismTooltipStyle(showDuration: Duration(milliseconds: -1)),
          child: SizedBox(width: 20, height: 20),
        ),
      ),
    );
    expect(tester.takeException(), isAssertionError);

    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: PrismTheme(
          data: PrismThemeData(
            tooltip: PrismTooltipStyle(
              waitDuration: Duration(milliseconds: -1),
            ),
          ),
          child: PrismTooltip(
            message: 'Tip',
            child: SizedBox(width: 20, height: 20),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isAssertionError);
  });
}
