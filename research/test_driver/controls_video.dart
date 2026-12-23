import 'dart:convert';
import 'dart:io';

import 'support/host.dart';

/// Record the reproducible tap/hold/drag fixture on a running simulator app.
Future<void> main() async {
  final simulator = Simulator.fromEnvironment();
  final out = outputDirectory('PRISM_CONTROLS_OUT');
  final driver = await connectDriver();
  final layout = await driver.requestMap({'op': 'layout'});
  File('${out.path}/layout.json').writeAsStringSync(jsonEncode(layout));
  final recording = await simulator.record('${out.path}/raw.mp4');
  Future<Map<String, dynamic>> state() async =>
      (await driver.requestMap({'op': 'layout'}))['state']
          as Map<String, dynamic>;

  Future<void> glide(double from, double to, double y, int ms) async {
    final clock = Stopwatch()..start();
    while (clock.elapsedMilliseconds < ms) {
      final t = (clock.elapsedMilliseconds / ms).clamp(0.0, 1.0);
      await driver.pointer('move', from + (to - from) * t, y);
      await pause(16);
    }
    await driver.pointer('move', to, y);
  }

  try {
    await driver.runUnsynchronized(() async {
      await pause(1000);
      for (final name in ['switch', 'slider', 'segments']) {
        final rect = (layout[name] as List).cast<num>();
        final left = rect[0].toDouble(), y = (rect[1] + rect[3] / 2).toDouble();
        final width = rect[2].toDouble();
        final double start, end, reverse;
        if (name == 'switch') {
          await driver.pointer('down', left + 20.5, y);
          await pause(100);
          await driver.pointer('up', left + 20.5, y);
          await pause(1300);
          start = left + 42.5;
          end = left + 20.5;
          reverse = start;
        } else if (name == 'slider') {
          start = left + 18.5 + (width - 37) * .4;
          end = left + width - 18.5;
          reverse = left + 18.5;
        } else {
          start = left + width / 2;
          end = left + width * 5 / 6;
          reverse = left + width / 6;
          await driver.pointer('down', start, y);
          await pause(100);
          await driver.pointer('up', start, y);
          await pause(1300);
        }
        await driver.pointer('down', start, y);
        await pause(1100);
        await simulator.screenshot('${out.path}/$name-held.png');
        final heldState = await state();
        if (name == 'switch' && heldState['switch'] != true) {
          throw StateError('Switch tap failed');
        }
        if (name == 'segments' && heldState['segments'] != 1) {
          throw StateError('Segment tap failed');
        }
        await glide(start, end, y, 2000);
        await pause(700);
        await glide(end, reverse, y, 2500);
        await pause(700);
        if (name == 'slider') {
          if (((await state())['slider'] as num) > .02) {
            throw StateError('Slider did not track the full reverse drag');
          }
        }
        await driver.pointer('up', reverse, y);
        await pause(1500);
      }
      await simulator.screenshot('${out.path}/rest.png');
    });
  } finally {
    await recording.stop();
    await driver.close();
  }
}
