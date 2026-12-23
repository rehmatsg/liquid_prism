import 'dart:convert';
import 'dart:io';

import 'package:flutter_driver/flutter_driver.dart';

import 'support/host.dart';

Future<void> main() async {
  final driver = await connectDriver();
  final out = outputDirectory('PRISM_COMPOSITION_OUT');
  final simulator = Simulator.fromEnvironment();
  final display = Platform.environment['PRISM_COMPOSITION_DISPLAY'];
  final manifest = <Object?>[];
  Future<Map<String, dynamic>> state() => driver.requestMap({'op': 'state'});
  Future<void> configure(Map<String, Object> options) =>
      driver.request({'op': 'configure', ...options});
  Future<void> capture(String name) async {
    await pause(600);
    final current = await state();
    if ((current['errors'] as List).isNotEmpty) {
      throw StateError(jsonEncode(current['errors']));
    }
    await simulator.screenshot('${out.path}/$name.png', display: display);
    manifest.add({'name': name, ...current});
    stdout.writeln('PASS $name');
  }

  try {
    await driver.runUnsynchronized(() async {
      for (final dark in [false, true]) {
        for (final rtl in [false, true]) {
          for (final dock in [
            'automatic',
            'top',
            'bottom',
            'leading',
            'trailing',
          ]) {
            await configure({
              'dark': dark,
              'rtl': rtl,
              'dock': dock,
              'fill': false,
              'textScale': 1,
            });
            await capture(
              '${dark ? 'dark' : 'light'}-${rtl ? 'rtl' : 'ltr'}-$dock',
            );
          }
        }
      }
      await configure({
        'dark': false,
        'rtl': false,
        'dock': 'bottom',
        'fill': true,
      });
      await capture('fill');
      await driver.tap(find.text('Save'));
      await pause(600);
      if ((await state())['saves'] != 1) {
        throw StateError('Save did not activate exactly once');
      }
      await driver.tap(find.byValueKey('composition-favorite'));
      await pause(600);
      if ((await state())['favorites'] != 1) {
        throw StateError('Custom action did not activate exactly once');
      }
      await configure({'dock': 'top', 'textScale': 1.6});
      await capture('large-text-top');
      await configure({'dock': 'leading', 'textScale': 1});
      await driver.request({'op': 'keyboard'});
      for (var attempt = 0; attempt < 20; attempt++) {
        if (((await state())['keyboard'] as num) > 0) break;
        await pause(250);
      }
      if (((await state())['keyboard'] as num) <= 0) {
        throw StateError('Software keyboard did not open');
      }
      await capture('keyboard-leading');
      await configure({'dock': 'bottom'});
      await driver.request({'op': 'keyboard'});
      await capture('keyboard-bottom');
      await configure({'dock': 'automatic'});
      await pause(1200);
      final restored = await state();
      if ((restored['errors'] as List).isNotEmpty) {
        throw StateError(jsonEncode(restored['errors']));
      }
      stdout.writeln('PASS restored layout after keyboard');
    });
  } finally {
    File(
      '${out.path}/manifest.json',
    ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(manifest));
    await driver.close();
  }
}
