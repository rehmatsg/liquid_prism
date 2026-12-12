import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

typedef TestDevice = ({Size size, FakeViewPadding padding});

const TestDevice iPhone = (
  size: Size(402, 874),
  padding: FakeViewPadding(top: 62, bottom: 34),
);
const TestDevice duo = (
  size: Size(466, 678),
  padding: FakeViewPadding(right: 84, bottom: 34),
);
const TestDevice duoUnfolded = (
  size: Size(951, 669),
  padding: FakeViewPadding(right: 84, bottom: 34),
);
const TestDevice duoUnfoldedPortrait = (
  size: Size(669, 951),
  padding: FakeViewPadding(top: 82, bottom: 34),
);
const TestDevice iPad = (
  size: Size(1024, 768),
  padding: FakeViewPadding(top: 24),
);

final TargetPlatformVariant iOS = TargetPlatformVariant.only(
  TargetPlatform.iOS,
);

void window(WidgetTester tester, TestDevice device, {double? keyboard}) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = device.size
    ..padding = device.padding
    ..viewPadding = device.padding;
  if (keyboard != null) {
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
  }
  addTearDown(tester.view.reset);
}

void phone(WidgetTester tester, {double keyboard = 0}) =>
    window(tester, iPhone, keyboard: keyboard);
