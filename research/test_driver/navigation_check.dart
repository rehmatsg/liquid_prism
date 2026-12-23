import 'dart:convert';
import 'dart:io';

import 'support/host.dart';

Future<void> main() async {
  final driver = await connectDriver();
  final out = outputDirectory('PRISM_NAVIGATION_OUT');
  final simulator = Simulator.fromEnvironment();
  final manifest = <Object?>[];
  final referencePath = Platform.environment['PRISM_NAVIGATION_REFERENCE'];
  final reference = referencePath == null
      ? const <dynamic>[]
      : jsonDecode(File(referencePath).readAsStringSync()) as List;
  double offset(Map<String, Object> entry, String phase, bool dark) {
    if (reference.isEmpty) return phase == 'down' ? 480 : 300;
    final native = reference.cast<Map<String, dynamic>>().firstWhere(
      (state) =>
          state['appearance'] == (dark ? 'dark' : 'light') &&
          state['mode'] == (entry['large'] == true ? 'large' : 'inline') &&
          state['minimization'] == entry['behavior'] &&
          state['restoration'] == (entry['restoration'] ?? 'automatic') &&
          state['phase'] == phase,
    );
    final minimized = entry['behavior'] == 'onScrollDown'
        ? phase == 'down' || entry['restoration'] == 'atScrollEdge'
        : entry['behavior'] == 'onScrollUp' && phase == 'up';
    final inset =
        (entry['large'] == true ? 168.13 : 116) - (minimized ? 54 : 0);
    return inset + 16 - (native['row0'] as List)[1] as double;
  }

  Future<void> capture(String name) async {
    await pause(800);
    final state = await driver.requestMap({'op': 'state'});
    if ((state['errors'] as List).isNotEmpty) {
      throw StateError('${state['errors']}');
    }
    await simulator.screenshot('${out.path}/$name.png');
    manifest.add({'name': name, ...state});
    stdout.writeln('PASS $name');
  }

  try {
    await driver.runUnsynchronized(() async {
      for (final sliver in [false, true]) {
        for (final dark
            in Platform.environment['PRISM_NAVIGATION_TRACES_ONLY'] == 'true'
                ? <bool>[]
                : [false, true]) {
          final prefix =
              '${sliver ? 'sliver' : 'scaffold'}-${dark ? 'dark' : 'light'}';
          for (final entry in [
            {'name': 'large-never', 'large': true, 'behavior': 'never'},
            {'name': 'inline-never', 'large': false, 'behavior': 'never'},
            {
              'name': 'large-onScrollDown-automatic',
              'large': true,
              'behavior': 'onScrollDown',
            },
            {
              'name': 'inline-onScrollDown-automatic',
              'large': false,
              'behavior': 'onScrollDown',
            },
            {
              'name': 'inline-onScrollDown-atScrollEdge',
              'large': false,
              'behavior': 'onScrollDown',
              'restoration': 'atScrollEdge',
            },
            {
              'name': 'inline-onScrollUp-automatic',
              'large': false,
              'behavior': 'onScrollUp',
            },
          ]) {
            await driver.request({
              'op': 'configure',
              'sliver': sliver,
              'dark': dark,
              ...entry,
            });
            final name = '$prefix-${entry['name']}';
            await capture('$name-rest');
            await driver.request({
              'op': 'scroll',
              'offset': offset(entry, 'down', dark),
            });
            await capture('$name-down');
            await driver.request({
              'op': 'scroll',
              'offset': offset(entry, 'up', dark),
            });
            await capture('$name-up');
          }
          await driver.request({
            'op': 'configure',
            'sliver': sliver,
            'dark': dark,
            'rtl': true,
            'alignment': 'leading',
            'textScale': 1.8,
          });
          await capture('$prefix-rtl-large-text');
        }
        await driver.request({'op': 'configure', 'sliver': sliver});
        await pause(200);
        for (final transition in ['enter', 'exit']) {
          final samples = await driver.request({
            'op': 'trace',
            'offset': transition == 'enter' ? 100 : 0,
          });
          File('${out.path}/${sliver ? 'sliver' : 'scaffold'}-$transition.json')
              .writeAsStringSync(samples);
        }
      }
    });
    stdout.writeln('PASS ${manifest.length} captures and 4 motion traces');
  } finally {
    File(
      '${out.path}/manifest.json',
    ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(manifest));
    await driver.close();
  }
}
