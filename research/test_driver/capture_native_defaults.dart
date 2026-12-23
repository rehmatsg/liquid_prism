import 'dart:convert';
import 'dart:io';

import 'support/host.dart';

Future<void> main(List<String> args) async {
  final driver = await connectDriver();
  final output = outputDirectory('PRISM_DEFAULTS_OUT');
  final scenarios = jsonDecode(File(args[0]).readAsStringSync()) as List;
  final simulator = Simulator.fromEnvironment();
  Future<void> capture(String id) async {
    await simulator.screenshot('${output.path}/$id-flutter.png');
    stdout.writeln(id);
  }

  try {
    await driver.runUnsynchronized(() async {
      if (args.contains('--states')) {
        final tabsOnly = args.contains('--tabs-only');
        final groups = <String, Map<String, dynamic>>{};
        for (final entry in scenarios.cast<Map>()) {
          final state = entry['state'] as String;
          final id = entry['id'] as String;
          groups[id.substring(0, id.length - state.length - 1)] =
              Map<String, dynamic>.from(entry);
        }
        for (final entry in groups.entries) {
          await driver.request({'op': 'scenario', ...entry.value});
          await pause(500);
          const targets = {
            'button': [105.0, 350.0],
            'prominent': [297.0, 350.0],
            'off': [86.1, 430.0],
            'on': [315.9, 430.0],
            'slider': [242.04, 510.0],
            'segment': [87.0, 590.0],
            'tab': [115.0, 822.0],
          };
          for (final target in targets.entries) {
            Future<void> pointer(String type) =>
                driver.pointer(type, target.value[0], target.value[1]);

            final captured = !tabsOnly || target.key == 'tab';
            await pointer('down');
            await pause(captured ? 900 : 250);
            if (captured) await capture('${entry.key}-${target.key}-held');
            await pointer('up');
            await pause(captured ? 750 : 400);
            if (captured) await capture('${entry.key}-${target.key}-released');
          }
        }
      } else {
        for (final scenario in scenarios) {
          await driver.request({'op': 'scenario', ...scenario as Map});
          await pause(700);
          await capture(scenario['id'] as String);
        }
      }
    });
  } finally {
    await driver.close();
  }
}
