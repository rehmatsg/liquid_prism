import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_driver/driver_extension.dart';
import 'package:liquid_prism/liquid_prism.dart';

import '../benchmarks/controls_main.dart' as demo;
import 'support/fixture.dart';

Future<void> main() async {
  final pointer = DriverPointer();
  enableFlutterDriverExtension(
    handler: (message) async {
      final request = jsonDecode(message!) as Map<String, dynamic>;
      if (request['op'] == 'layout') {
        final result = <String, Object>{};
        final state = <String, Object>{};
        result['state'] = state;
        void visit(Element element) {
          final widget = element.widget;
          if (widget is PrismSwitch && widget.key == const ValueKey('switch')) {
            state['switch'] = widget.value;
          }
          if (widget is PrismSlider && widget.key == const ValueKey('slider')) {
            state['slider'] = widget.value;
          }
          if (widget is PrismSegmentedControl<int> &&
              widget.key == const ValueKey('segments')) {
            state['segments'] = widget.selectedValue;
          }
          if (element is StatefulElement &&
              element.state is ScrollableState &&
              !state.containsKey('scroll')) {
            state['scroll'] =
                (element.state as ScrollableState).position.pixels;
          }
          final key = element.widget.key;
          if (key is ValueKey &&
              ['switch', 'slider', 'segments'].contains(key.value)) {
            final box = element.findRenderObject()! as RenderBox;
            result[key.value as String] = screenFrame(box);
          }
          element.visitChildElements(visit);
        }

        visit(WidgetsBinding.instance.rootElement!);
        return jsonEncode(result);
      }
      pointer.handle(request);
      return 'ok';
    },
  );
  await demo.main();
}
