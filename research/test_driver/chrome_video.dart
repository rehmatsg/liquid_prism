import 'dart:convert';
import 'dart:io';

import 'support/host.dart';

/// Reproducible simulator interaction and video capture for toolbar/search.
Future<void> main() async {
  final simulator = Simulator.fromEnvironment();
  final out = outputDirectory('PRISM_CONTROLS_OUT');
  final driver = await connectDriver();
  final recording = await simulator.record('${out.path}/raw.mp4');
  final layouts = <String, dynamic>{};
  Future<Map<String, dynamic>> layout() => driver.requestMap({'op': 'layout'});

  Future<void> tap(String key, {int hold = 100}) async {
    final box = ((await layout())[key] as List).cast<num>();
    final x = (box[0] + box[2] / 2).toDouble(),
        y = (box[1] + box[3] / 2).toDouble();
    await driver.pointer('down', x, y);
    await pause(hold);
    await driver.pointer('up', x, y);
    await pause(700);
  }

  Future<void> snapshot(String name) async {
    layouts[name] = await layout();
    await simulator.screenshot('${out.path}/$name.png');
  }

  Future<void> type(String text) async {
    for (var i = 1; i <= text.length; i++) {
      await driver.request({'op': 'text', 'text': text.substring(0, i)});
      await pause(160);
    }
  }

  try {
    await driver.runUnsynchronized(() async {
      await pause(1000);
      await snapshot('dark-rest');
      await tap('favorite', hold: 1000);
      await tap('share');
      await tap('more', hold: 700);
      await tap('previous', hold: 1000);
      await tap('next');
      await tap('compose', hold: 1000);
      await tap('editor');
      await pause(800);
      await snapshot('dark-focused');
      await type('Prism');
      await pause(600);
      await snapshot('dark-filled');
      await tap('Clear');
      await pause(400);
      await type('Glass');
      await pause(600);
      await tap('Cancel', hold: 700);
      await pause(1000);
      await tap('appearance');
      await snapshot('light-rest');
      await tap('favorite', hold: 900);
      await tap('compose', hold: 900);
      await tap('editor');
      await pause(800);
      await type('Search');
      await pause(600);
      await snapshot('light-filled');
      await tap('Cancel');
      await pause(1000);
      File('${out.path}/layout.json').writeAsStringSync(jsonEncode(layouts));
    });
  } finally {
    await recording.stop();
    await driver.close();
  }
}
