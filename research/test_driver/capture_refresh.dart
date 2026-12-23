import 'dart:io';

import 'support/host.dart';

/// Run against test_driver/showcase.dart on an Impeller simulator or device.
Future<void> main(List<String> args) async {
  final out = Directory(args.single)..createSync(recursive: true);
  final driver = await connectDriver();
  Future<void> dragTo(int from, int to) async {
    for (var y = from; y <= to; y += 5) {
      await driver.pointer('move', 180, y.toDouble());
      await pause(16);
    }
  }

  Future<void> capture(String name) async {
    await File('${out.path}/$name.png').writeAsBytes(await driver.screenshot());
  }

  try {
    await driver.runUnsynchronized(() async {
      await File('${out.path}/device.json')
          .writeAsString(await driver.request({'op': 'system-chrome'}));
      for (final compact in [false, true]) {
        for (final dark in [false, true]) {
          final name =
              '${compact ? 'compact' : 'large'}-${dark ? 'dark' : 'light'}';
          await driver.request({
            'op': 'scenario',
            'screen': 'refresh',
            'dark': dark,
            'compact': compact,
          });
          await pause(800);
          await driver.pointer('down', 180, 350);
          await dragTo(355, 390);
          await capture('$name-early');
          await dragTo(395, 450);
          await pause(180);
          await capture('$name-attached');
          await dragTo(455, 750);
          await pause(350);
          await capture('$name-detached');
          await driver.pointer('up', 180, 750);
          await pause(300);
          await capture('$name-refreshing');
          await pause(2200);
        }
      }
    });
  } finally {
    await driver.close();
  }
}
