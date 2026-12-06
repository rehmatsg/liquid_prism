import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:liquid_prism/liquid_prism.dart';

import 'stress_scenario.dart';

const _label = String.fromEnvironment('STRESS_LABEL', defaultValue: 'local');

/// Runs the glass stress scenario once, writes `prism_stress_report.json` and
/// `prism_stress_summary.md` to the temporary directory, and exits.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prism.initialize();
  try {
    await const MethodChannel(
      'liquid_prism/bench',
    ).invokeMethod<void>('setup', {'brightness': .5});
  } on MissingPluginException {
    stdout.writeln('STRESS no bench channel: no thermal state or brightness');
  }
  final directory = Directory.systemTemp.path;
  final report = File('$directory/prism_stress_report.json');
  final summary = File('$directory/prism_stress_summary.md');
  for (final file in [report, summary]) {
    if (file.existsSync()) file.deleteSync();
  }
  final driver = StressDriver();
  runApp(StressApp(driver: driver));
  await Future<void>.delayed(const Duration(seconds: 2));
  final result = await StressScenario(
    driver: driver,
    recorder: StressRecorder(),
  ).run(label: _label);
  summary.writeAsStringSync(result.toMarkdown());
  File('${report.path}.partial')
    ..writeAsStringSync(result.toJsonString())
    ..renameSync(report.path);
  stdout
    ..write(result.toMarkdown())
    ..writeln('STRESS_SUMMARY ${summary.path}')
    ..writeln('STRESS_REPORT ${report.path}')
    ..writeln('STRESS_DONE');
  await stdout.flush();
  exit(0);
}
