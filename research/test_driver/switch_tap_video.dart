import 'dart:convert';
import 'dart:io';

import 'support/host.dart';

/// Quick on/off taps with frame geometry for the native timing comparison.
Future<void> main() async {
  final simulator = Simulator.fromEnvironment();
  final out = outputDirectory('PRISM_LENS_OUT');
  final driver = await connectDriver();
  Future<Map<String, dynamic>> layout() => driver.requestMap({'op': 'layout'});
  Recording? video;
  try {
    await driver.runUnsynchronized(() async {
      await driver.request({'op': 'scenario', 'screen': 'switches'});
      await pause(1200);
      final initial = await layout();
      final rect = (initial['geometry']['Let it glow'] as List).cast<num>();
      final x = (rect[0] + rect[2] / 2).toDouble();
      final y = (rect[1] + rect[3] / 2).toDouble();
      video = await simulator.record('${out.path}/switch-taps-raw.mp4');
      final clock = Stopwatch()..start();
      final samples = <Map<String, Object?>>[];
      final events = <Map<String, Object?>>[];
      Future<void> pointer(String type) async {
        events.add({'type': type, 't': clock.elapsedMicroseconds / 1e6});
        await driver.pointer(type, x, y);
      }

      await pause(400);
      for (var i = 0; i < 4; i++) {
        await pointer('down');
        await pause(67);
        await pointer('up');
        final settling = Stopwatch()..start();
        while (settling.elapsedMilliseconds < 1000) {
          samples.add({
            't': clock.elapsedMicroseconds / 1e6,
            ...await layout(),
          });
          await pause(16);
        }
      }
      File('${out.path}/switch-taps-motion.json').writeAsStringSync(
        jsonEncode({'initial': initial, 'events': events, 'samples': samples}),
      );
      stdout.writeln('Switch center: $x, $y');
    });
  } finally {
    await video?.stop();
    await driver.close();
  }
}
