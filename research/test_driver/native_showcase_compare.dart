import 'dart:convert';
import 'dart:io';

import 'support/host.dart';

/// Captures both implementations in matching states on one simulator.
/// Install/launch NativeShowcase with --inspect, and run showcase.dart first.
Future<void> main() async {
  final simulator = Simulator.fromEnvironment();
  final out = outputDirectory('PRISM_COMPARE_OUT');
  const native = 'com.rehmat.glassshowcase.native';
  const flutter = 'dev.rehmatsg.liquidPrismExample';
  await simulator.launch(flutter);
  final driver = await connectDriver();

  final container = await simulator.simctl([
    'get_app_container',
    simulator.id,
    native,
    'data',
  ]);
  final documents = Directory('$container/Documents');
  final filter = Platform.environment['PRISM_COMPARE_CASES']?.split(',');
  final screens = [
    'explore',
    'studio',
    'library',
    'surfaces',
    'buttons',
    'switches',
    'sliders',
    'segments',
    'tabs',
    'toolbar',
    'menus',
    'search',
  ];
  final cases = <Map<String, Object>>[];
  for (final dark in [false, true]) {
    final mode = dark ? 'dark' : 'light';
    for (final screen in screens) {
      cases.add({'id': '$screen-$mode', 'screen': screen, 'dark': dark});
    }
    for (final panel in [
      'look-feel',
      'optics',
      'artwork',
      'explore-controls',
    ]) {
      final screen = panel == 'explore-controls' ? 'explore' : 'studio';
      cases.add({
        'id': '$panel-$mode',
        'screen': screen,
        'dark': dark,
        'scroll': panel,
      });
    }
  }
  final manifest = File('${out.path}/manifest.json');
  final completed = manifest.existsSync()
      ? (jsonDecode(manifest.readAsStringSync()) as List)
            .map((entry) => Map<String, Object>.from(entry as Map))
            .toList()
      : <Map<String, Object>>[];
  try {
    await driver.runUnsynchronized(() async {
      for (final scenario in cases) {
        final id = scenario['id']! as String;
        if (filter != null && !filter.contains(id)) continue;
        await simulator.launch(flutter);
        await pause(300);
        await driver.request({'op': 'scenario', ...scenario});
        await pause(1100);
        if (scenario['scroll'] != null) {
          final response = await driver.request({
            'op': 'scroll-panel',
            'panel': scenario['scroll'],
          });
          if (response != 'ok') throw StateError('$id: $response');
          await pause(500);
        }
        final flutterData = await driver.request({'op': 'layout'});
        final decoded = jsonDecode(flutterData) as Map<String, dynamic>;
        if (decoded['geometry'] is! Map) {
          throw StateError(
            'Restart showcase.dart to register comparison handlers',
          );
        }
        File('${out.path}/$id-flutter.json').writeAsStringSync(flutterData);
        await simulator.screenshot('${out.path}/$id-flutter.png');

        await simulator.simctl([
          'launch',
          '--terminate-running-process',
          simulator.id,
          native,
          '--inspect',
        ]);
        await pause(1200);
        final data = File('${documents.path}/$id.json');
        if (data.existsSync()) data.deleteSync();
        File('${documents.path}/command.json')
            .writeAsStringSync(jsonEncode({...scenario, 'snapshot': id}));
        await pause(1600);
        if (!data.existsSync()) throw StateError('No native geometry for $id');
        final captured = jsonDecode(data.readAsStringSync()) as Map;
        if (captured['dark'] != scenario['dark']) {
          throw StateError('Native appearance was not applied for $id');
        }
        data.copySync('${out.path}/$id-native.json');
        await simulator.screenshot('${out.path}/$id-native.png');
        completed.removeWhere((entry) => entry['id'] == id);
        completed.add(scenario);
        stdout.writeln('Captured $id');
        File('${out.path}/manifest.json').writeAsStringSync(
          const JsonEncoder.withIndent('  ').convert(completed),
        );
      }
      // Resume Flutter before the driver's final frame-sync request: iOS
      // suspends the VM service while the native reference is foreground.
      await simulator.launch(flutter);
      await pause(300);
    });
  } finally {
    await driver.close();
  }
}
