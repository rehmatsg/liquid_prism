import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_driver/driver_extension.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/prism_system_chrome.dart';
import 'package:liquid_prism/src/rendering/recipe.dart' show PrismRole;
import 'package:liquid_prism/src/rendering/surface.dart' show RawPrismSurface;
import 'package:liquid_prism_example/app/app_scope.dart';
import 'package:liquid_prism_example/app/app_settings.dart';
import 'package:liquid_prism_example/app/shell.dart';
import 'package:liquid_prism_example/features/components/catalogue.dart';
import 'package:liquid_prism_example/features/components/pages/refresh_pages.dart';
import 'package:liquid_prism_example/features/studio/lens_canvas.dart';
import 'package:liquid_prism_example/showcase_main.dart' as app;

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

void _selectTab(AppTab tab) {
  final scaffold = _find(
    (widget) =>
        widget is PrismScaffold && widget.tabBar?.key == Shell.tabBarKey,
  )?.widget;
  final bar = (scaffold as PrismScaffold?)?.tabBar;
  if (bar is PrismTabBar) bar.onSelected?.call(tab.index);
}

Future<void> main() async {
  var last = Offset.zero;
  final clock = Stopwatch()..start();
  enableFlutterDriverExtension(
    enableTextEntryEmulation: false,
    handler: (message) async {
      final request = jsonDecode(message!);
      if (request['op'] == 'vertical-bar') {
        _scope.settings.verticalBars = request['enabled'] == true;
        return 'ok';
      }
      if (request['op'] == 'system-chrome') {
        final chrome = SystemChromeListener.instance.value.value;
        return jsonEncode({
          'glassTint': PrismSystemChrome.deviceGlassTintAmount.value,
          'reduceTransparency':
              SystemChromeListener.instance.reduceTransparency.value,
          'edge': chrome?.verticalBarEdge?.name,
          'behavior': chrome?.verticalBarBehavior.name,
          'safeRight': () {
            final view = WidgetsBinding.instance.platformDispatcher.views.first;
            return view.viewPadding.right / view.devicePixelRatio;
          }(),
          'occlusions': [
            for (final o in chrome?.occlusions ?? const [])
              if (o.active)
                [o.frame.left, o.frame.top, o.frame.width, o.frame.height],
          ],
          'divisions': [
            for (final d in chrome?.divisions ?? const [])
              [
                d.frame.left,
                d.frame.top,
                d.frame.width,
                d.frame.height,
                if (d.active) 1 else 0,
              ],
          ],
        });
      }
      if (request['op'] == 'scenario') {
        final scope = _scope;
        final settings = scope.settings
          ..appearance = request['dark'] == true
              ? Appearance.dark
              : Appearance.light
          ..material = request['clear'] == true
              ? PrismGlassVariant.clear
              : PrismGlassVariant.regular
          ..accent = request['accent'] as String? ?? 'blue'
          ..tabLabels = request['labels'] == false
              ? TabLabels.hidden
              : TabLabels.automatic
          ..sidebar = request['sidebar'] == true;
        scope.studio.wallpaper = request['wallpaper'] as int? ?? 0;
        final shell = _find((widget) => widget is Shell)!;
        final navigator = Navigator.of(shell)
          ..popUntil((route) => route.isFirst);
        final screen = request['screen'] as String;
        final tab = switch (screen) {
          'chats' || 'explore' => AppTab.chats,
          'studio' => AppTab.studio,
          'settings' => AppTab.settings,
          _ => AppTab.components,
        };
        _selectTab(tab);
        await WidgetsBinding.instance.endOfFrame;
        final entry = catalogue
            .where((entry) => entry.id == screen)
            .firstOrNull;
        if (screen == 'refresh') {
          await navigator.push<void>(
            CupertinoPageRoute(
              builder: (_) =>
                  RefreshFeedPage(compact: request['compact'] != false),
            ),
          );
        } else if (entry != null) {
          await navigator.push<void>(
            CupertinoPageRoute(builder: entry.builder),
          );
        }
        return settings.appearance.name;
      }
      if (request['op'] == 'layout' || request['op'] == 'scroll-panel') {
        final geometry = <String, List<double>>{};
        final glass = <Map<String, Object?>>[];
        double? textScale;
        Element? scrollTarget;

        void visit(Element element) {
          final widget = element.widget;
          if (widget is AppScope) {
            textScale = MediaQuery.textScalerOf(element).scale(1);
          }
          final box = element.findRenderObject();
          if (box is RenderBox && box.hasSize && box.attached) {
            final rect = MatrixUtils.transformRect(
              box.getTransformTo(null),
              Offset.zero & box.size,
            );
            final frame = [rect.left, rect.top, rect.width, rect.height];
            String? name;
            if (widget is PrismSwitch) name = widget.label;
            if (widget is PrismSlider) name = widget.label;
            if (widget is PrismSegmentedControl) name = widget.label;
            if (widget is PrismButton) name = widget.label;
            if (widget is PrismTabBar) {
              name = widget.key == Shell.tabBarKey
                  ? 'showcase-navigation'
                  : 'component-tabs';
            }
            if (widget is PrismFormSection && widget.header is Text) {
              name = 'section:${(widget.header! as Text).data}';
            }
            if (widget.key == LensCanvas.lensKey) name = 'studio-lens';
            if (widget.key is ValueKey<String>) {
              final key = (widget.key! as ValueKey<String>).value;
              if (key.startsWith('studio-') ||
                  key.endsWith('-preview') ||
                  key.endsWith('-search')) {
                name = key;
              }
            }
            if (name != null) {
              geometry[name] = frame;
              if (name == request['panel'] ||
                  name == 'section:${request['panel']}') {
                scrollTarget = element;
              }
            }
            if (widget is RawPrismSurface) {
              // ignore: invalid_use_of_internal_member
              if (widget.role == PrismRole.tabBar) {
                element.visitAncestorElements((ancestor) {
                  if (ancestor.widget is PrismTabBar) {
                    geometry[ancestor.widget.key == Shell.tabBarKey
                            ? 'showcase-navigation'
                            : 'component-tabs'] =
                        frame;
                    return false;
                  }
                  return true;
                });
              }
              String? owner;
              element.visitAncestorElements((ancestor) {
                final w = ancestor.widget;
                if (w is PrismSwitch) owner = w.label;
                if (w is PrismSlider) owner = w.label;
                if (w is PrismSegmentedControl) owner = w.label;
                return owner == null;
              });
              glass.add({
                // ignore: invalid_use_of_internal_member
                'role': widget.role.toString(),
                'owner': owner,
                'frame': frame,
              });
            }
          }
          element.visitChildElements(visit);
        }

        visit(WidgetsBinding.instance.rootElement!);
        if (request['op'] == 'scroll-panel') {
          if (scrollTarget == null) return 'missing panel';
          await Scrollable.ensureVisible(scrollTarget!);
          return 'ok';
        }
        return jsonEncode({
          'geometry': geometry,
          'glass': glass,
          'textScale': textScale,
        });
      }
      if (request['op'] == 'menu-state') {
        return jsonEncode({
          'native': await prismMenus.supportsNativeMenu,
          'presented': prismMenus.isPresented,
        });
      }
      if (request['op'] == 'text') {
        void fill(Element element) {
          final widget = element.widget;
          if (widget is EditableText && widget.focusNode.hasFocus) {
            final text = request['text'] as String;
            widget.controller.value = TextEditingValue(
              text: text,
              selection: TextSelection.collapsed(offset: text.length),
            );
            widget.onChanged?.call(text);
          }
          element.visitChildElements(fill);
        }

        fill(WidgetsBinding.instance.rootElement!);
      }
      if (request['op'] == 'pointer') {
        final position = Offset(
          (request['x'] as num).toDouble(),
          (request['y'] as num).toDouble(),
        );
        GestureBinding.instance.handlePointerEvent(switch (request['type']) {
          'down' => PointerDownEvent(
            position: position,
            pointer: 7,
            buttons: kPrimaryButton,
            timeStamp: clock.elapsed,
          ),
          'move' => PointerMoveEvent(
            position: position,
            delta: position - last,
            pointer: 7,
            buttons: kPrimaryButton,
            timeStamp: clock.elapsed,
          ),
          _ => PointerUpEvent(
            position: position,
            pointer: 7,
            timeStamp: clock.elapsed,
          ),
        });
        last = position;
      }
      return 'ok';
    },
  );
  await app.main();
}
