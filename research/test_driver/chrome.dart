import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_driver/driver_extension.dart';
import 'package:liquid_prism/primitives.dart';

import '../benchmarks/chrome_main.dart' as demo;
import 'support/fixture.dart';

Future<void> main() async {
  final pointer = DriverPointer();
  enableFlutterDriverExtension(
    enableTextEntryEmulation: false,
    handler: (message) async {
      final request = jsonDecode(message!) as Map<String, dynamic>;
      if (request['op'] == 'text') {
        void fill(Element element) {
          if (element.widget is CupertinoTextField) {
            final text = request['text'] as String;
            (element.widget as CupertinoTextField).controller!.value =
                TextEditingValue(
                  text: text,
                  selection: TextSelection.collapsed(offset: text.length),
                );
          }
          element.visitChildElements(fill);
        }

        fill(WidgetsBinding.instance.rootElement!);
        return 'ok';
      }
      if (request['op'] == 'layout') {
        final result = <String, Object>{};
        void visit(Element element) {
          final widget = element.widget;
          final name = widget.key is ValueKey
              ? '${(widget.key as ValueKey).value}'
              : widget is CupertinoTextField
              ? 'editor'
              : null;
          final box = element.findRenderObject();
          if (name != null && box is RenderBox && box.hasSize) {
            result[name] = screenFrame(box);
          }
          if (widget is PrismPressable &&
              (widget.label == 'Clear' || widget.label == 'Cancel')) {
            result[widget.label] = screenFrame(box! as RenderBox);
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
