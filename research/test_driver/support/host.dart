import 'dart:convert';
import 'dart:io';

import 'package:flutter_driver/flutter_driver.dart';

/// Connects to the fixture whose VM service URL is in `DART_VM_SERVICE_URL`.
Future<FlutterDriver> connectDriver() => FlutterDriver.connect(
  dartVmServiceUrl: Platform.environment['DART_VM_SERVICE_URL'],
);

/// Creates the output directory that the environment [variable] names.
Directory outputDirectory(String variable) =>
    Directory(Platform.environment[variable]!)..createSync(recursive: true);

Future<void> pause(int milliseconds) =>
    Future<void>.delayed(Duration(milliseconds: milliseconds));

/// The JSON requests that the fixtures' driver extensions answer.
extension FixtureRequests on FlutterDriver {
  Future<String> request(Map<String, Object?> message) =>
      requestData(jsonEncode(message));

  Future<Map<String, dynamic>> requestMap(Map<String, Object?> message) async =>
      jsonDecode(await request(message)) as Map<String, dynamic>;

  /// Sends a `down`, `move` or `up` event of the fixture's one finger.
  Future<void> pointer(String type, double x, double y) =>
      request({'op': 'pointer', 'type': type, 'x': x, 'y': y});
}

/// A booted simulator, driven through `simctl`.
class Simulator {
  const Simulator(this.id);

  /// The simulator that `PRISM_SIMULATOR_ID` names.
  Simulator.fromEnvironment()
    : id = Platform.environment['PRISM_SIMULATOR_ID']!;

  final String id;

  Future<void> launch(String bundle, [List<String> arguments = const []]) =>
      simctl(['launch', id, bundle, ...arguments]);

  Future<void> screenshot(String path, {String? display}) => simctl([
    'io',
    id,
    'screenshot',
    if (display != null) '--display=$display',
    path,
  ]);

  /// Records the screen to [path] until [Recording.stop].
  Future<Recording> record(String path, {String? display}) async {
    final process = await Process.start('xcrun', [
      'simctl',
      'io',
      id,
      'recordVideo',
      if (display != null) '--display=$display',
      '-f',
      '--codec=h264',
      path,
    ]);
    process.stdout.drain<void>();
    process.stderr.transform(utf8.decoder).listen(stdout.write);
    return Recording._(process);
  }

  /// Runs `simctl` and returns what it printed.
  Future<String> simctl(List<String> arguments) async {
    final result = await Process.run('xcrun', ['simctl', ...arguments]);
    if (result.exitCode != 0) throw StateError('${result.stderr}');
    return '${result.stdout}'.trim();
  }
}

/// A running `simctl io recordVideo`.
class Recording {
  Recording._(this._process);

  final Process _process;

  /// Ends the recording and waits for the file to be written.
  Future<void> stop() async {
    _process.kill(ProcessSignal.sigint);
    final code = await _process.exitCode;
    if (code != 0) throw StateError('Recording failed: $code');
  }
}
