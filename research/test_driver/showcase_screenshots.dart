import 'dart:io';

import 'support/host.dart';

/// Saves a screenshot of each showcase screen, in light and dark appearance.
///
/// Launch `showcase.dart` on a simulator first, then run with
/// `DART_VM_SERVICE_URL`, `PRISM_SIMULATOR_ID` and `PRISM_SCREENSHOT_OUT`.
/// Optional: `PRISM_SCREENSHOT_PREFIX` names the files (for example `duo`),
/// `PRISM_SCREENSHOT_DISPLAY` picks a display on multi-display simulators, and
/// `PRISM_SCREENSHOT_CASES=explore,tabs` limits the screens, and
/// `PRISM_SCREENSHOT_SIDEBAR=true` shows tabs in a sidebar at regular width.
Future<void> main() async {
  final env = Platform.environment;
  final simulator = Simulator.fromEnvironment();
  final out = outputDirectory('PRISM_SCREENSHOT_OUT');
  final prefix = env['PRISM_SCREENSHOT_PREFIX'] ?? 'showcase';
  final display = switch (env['PRISM_SCREENSHOT_DISPLAY']) {
    null || '' => null,
    final value => value,
  };
  final cases = switch (env['PRISM_SCREENSHOT_CASES']) {
    null || '' => [
      'explore',
      'studio',
      'library',
      'tabs',
      'toolbar',
      'menus',
      'buttons',
    ],
    final value => value.split(','),
  };
  final sidebar = env['PRISM_SCREENSHOT_SIDEBAR'] == 'true';
  final driver = await connectDriver();
  try {
    for (final dark in [false, true]) {
      for (final screen in cases) {
        await driver.request({
          'op': 'scenario',
          'screen': screen,
          'dark': dark,
          'sidebar': sidebar,
        });
        // Let route transitions and glass springs settle.
        await pause(1400);
        final file =
            '${out.path}/$prefix-$screen-${dark ? 'dark' : 'light'}.png';
        await simulator.screenshot(file, display: display);
        stdout.writeln(file);
      }
    }
  } finally {
    await driver.close();
  }
}
