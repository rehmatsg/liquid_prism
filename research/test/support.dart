import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';

/// Sizes the test window as a 402 x 874 point iPhone with its safe areas.
void usePhone(WidgetTester tester) {
  tester.view
    ..devicePixelRatio = 3
    ..physicalSize = const Size(1206, 2622)
    ..padding = const FakeViewPadding(top: 186, bottom: 102)
    ..viewPadding = const FakeViewPadding(top: 186, bottom: 102);
  addTearDown(tester.view.reset);
}

/// Records pushes, pops and back gestures as `<event> <page, sheet or root>`.
class RouteLog extends NavigatorObserver {
  final events = <String>[];

  String _name(Route<dynamic> route) => switch (route) {
    CupertinoSheetRoute() => 'sheet',
    _ when route.isFirst => 'root',
    _ => 'page',
  };

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (previousRoute != null) events.add('push ${_name(route)}');
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      events.add('pop ${_name(route)}');

  @override
  void didStartUserGesture(Route<dynamic> route, Route<dynamic>? previous) =>
      events.add('gesture ${_name(route)}');
}
