import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/primitives.dart' show PrismPressable;
import 'package:liquid_prism_example/app/app_scope.dart';
import 'package:liquid_prism_example/app/app_settings.dart';
import 'package:liquid_prism_example/app/shell.dart';
import 'package:liquid_prism_example/app/showcase_app.dart';
import 'package:liquid_prism_example/features/components/catalogue.dart';
import 'package:liquid_prism_example/features/chat/composer.dart';
import 'package:liquid_prism_example/features/chats/chats_tab.dart';

const _phone = Size(402, 874);
const _phoneInsets = EdgeInsets.only(top: 62, bottom: 34);
const _wide = Size(1180, 820);
const _wideInsets = EdgeInsets.only(top: 24, bottom: 20);

final _frame = ValueNotifier<(Size, EdgeInsets)>((_phone, _phoneInsets));
final _boundary = GlobalKey();
late final Directory _out;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prism.initialize();
  _out = Directory('${Directory.systemTemp.path}/showcase_capture')
    ..createSync(recursive: true);
  stdout.writeln('CAPTURE_OUT ${_out.path}');
  stdout.writeln('CAPTURE_SHADERS ${Prism.isShaderSupported}');
  runApp(const _Host());
  await Future<void>.delayed(const Duration(milliseconds: 1500));
  ui.PlatformDispatcher.instance
    ..onBeginFrame = (_) {}
    ..onDrawFrame = () {};
  _clock =
      SchedulerBinding.instance.currentSystemFrameTimeStamp +
      const Duration(seconds: 1);
  await _wait(500);
  try {
    await _script();
  } on Object catch (error, stack) {
    stdout.writeln('CAPTURE_ERROR $error\n$stack');
  }
  stdout.writeln('CAPTURE_DONE');
  await stdout.flush();
  exit(0);
}

class _Host extends StatelessWidget {
  const _Host();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _frame,
    builder: (context, frame, _) {
      final (size, insets) = frame;
      final media = MediaQueryData.fromView(View.of(context)).copyWith(
        size: size,
        padding: insets,
        viewPadding: insets,
        viewInsets: EdgeInsets.zero,
        textScaler: TextScaler.noScaling,
        devicePixelRatio: 3,
      );
      return Directionality(
        textDirection: TextDirection.ltr,
        child: Align(
          alignment: Alignment.topLeft,
          child: OverflowBox(
            alignment: Alignment.topLeft,
            minWidth: size.width,
            maxWidth: size.width,
            minHeight: size.height,
            maxHeight: size.height,
            child: RepaintBoundary(
              key: _boundary,
              child: MediaQuery(
                data: media,
                child: DefaultAssetBundle(
                  bundle: _ExampleAssets(),
                  child: const ShowcaseApp(),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}

Duration _clock = Duration.zero;

Future<void> _wait(int milliseconds) async {
  const step = Duration(microseconds: 16667);
  for (var spent = 0; spent < milliseconds * 1000; spent += 16667) {
    await Future<void>.delayed(step);
    _clock += step;
    SchedulerBinding.instance
      ..handleBeginFrame(_clock)
      ..handleDrawFrame();
  }
}

class _ExampleAssets extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) => rootBundle.load(_map(key));

  @override
  Future<ImmutableBuffer> loadBuffer(String key) =>
      rootBundle.loadBuffer(_map(key));

  static String _map(String key) =>
      key.startsWith('assets/') ? 'packages/liquid_prism_example/$key' : key;
}

Element? _find(bool Function(Widget widget) test) {
  Element? found;
  void visit(Element element) {
    if (found != null) return;
    if (test(element.widget)) {
      found = element;
      return;
    }
    element.visitChildElements(visit);
  }

  visit(WidgetsBinding.instance.rootElement!);
  return found;
}

AppScope get _scope =>
    _find((widget) => widget is AppScope)!.widget as AppScope;

NavigatorState get _navigator =>
    Navigator.of(_find((widget) => widget is Shell)!);

Future<void> _tab(AppTab tab) async {
  final scaffold = _find(
    (widget) =>
        widget is PrismScaffold && widget.tabBar?.key == Shell.tabBarKey,
  )?.widget;
  final bar = (scaffold as PrismScaffold?)?.tabBar;
  if (bar is PrismTabBar) bar.onSelected?.call(tab.index);
  await _wait(900);
}

Future<void> _home() async {
  _navigator.popUntil((route) => route.isFirst);
  await _wait(700);
}

Future<void> _open(String id) async {
  final context = _find((widget) => widget is Shell)!;
  final chats = _scope.chats;
  openConversation(context, chats.byId(id) ?? chats.newAssistantChat());
  await _wait(1000);
}

Future<void> _send() async {
  final button = _find((widget) => widget.key == Composer.sendKey)!.widget;
  await (button as PrismPressable).onPressed!();
  await _wait(300);
}

void _type(String text) {
  void fill(Element element) {
    final widget = element.widget;
    if (widget is EditableText && widget.controller.text.isEmpty) {
      widget.controller.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
      widget.onChanged?.call(text);
      return;
    }
    element.visitChildElements(fill);
  }

  final composer = _find(
    (widget) => widget.key == const ValueKey('composer-field'),
  );
  if (composer != null) fill(composer);
}

Future<void> _shot(String name) async {
  await _wait(600);
  final boundary =
      _boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: 3);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  File('${_out.path}/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  stdout.writeln('CAPTURE_SHOT $name');
}

Future<void> _openEntry(String id) async {
  final entry = catalogue.firstWhere((entry) => entry.id == id);
  unawaited(_navigator.push<void>(CupertinoPageRoute(builder: entry.builder)));
  await _wait(1100);
}

Future<void> _script() async {
  for (final appearance in [Appearance.light, Appearance.dark]) {
    final mode = appearance.name;
    _frame.value = (_phone, _phoneInsets);
    _scope.settings.appearance = appearance;
    await _home();
    await _tab(AppTab.chats);
    await _shot('$mode-chats');

    await _open('prism');
    _type('Plan a weekend in Lisbon');
    await _wait(500);
    await _send();
    await _wait(2600);
    await _shot('$mode-chat-streaming');
    await _wait(9000);
    await _shot('$mode-chat-reply');
    await _home();

    await _open('new');
    await _shot('$mode-chat-empty');
    _type(
      'Could you help me plan a quiet weekend away?\nSomewhere with good '
      'coffee, a long walk\nand no more than two hours on a train.',
    );
    await _shot('$mode-composer-multiline');
    await _home();

    await _tab(AppTab.components);
    await _shot('$mode-components');
    for (final id in ['buttons', 'segmented', 'toolbars', 'scroll-edges']) {
      await _openEntry(id);
      await _shot('$mode-component-$id');
      await _home();
    }

    await _tab(AppTab.studio);
    _scope.studio
      ..reset()
      ..expanded = false;
    await _wait(500);
    await _shot('$mode-studio-collapsed');
    _scope.studio.expanded = true;
    await _shot('$mode-studio-expanded');
    _scope.studio.expanded = false;

    await _tab(AppTab.settings);
    await _shot('$mode-settings');
  }

  _scope.settings.appearance = Appearance.light;
  _frame.value = (_wide, _wideInsets);
  await _wait(800);
  await _home();
  await _tab(AppTab.chats);
  await _shot('wide-chats');
  await _tab(AppTab.studio);
  _scope.studio.expanded = true;
  await _shot('wide-studio');
  _scope.studio.expanded = false;
  await _tab(AppTab.components);
  await _openEntry('sidebar');
  await _shot('wide-component-sidebar');
}
