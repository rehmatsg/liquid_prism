import 'dart:convert';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_driver/driver_extension.dart';
import 'package:liquid_prism/liquid_prism.dart';

import '../benchmarks/composition_main.dart';
import 'support/fixture.dart';

Future<void> main() async {
  final key = GlobalKey<CompositionExampleState>();
  final errors = recordFlutterErrors();
  enableFlutterDriverExtension(
    enableTextEntryEmulation: false,
    handler: (message) async {
      final request = jsonDecode(message!) as Map<String, dynamic>;
      final state = key.currentState!;
      if (request['op'] == 'configure') {
        state.configure(
          dark: request['dark'] as bool?,
          rtl: request['rtl'] as bool?,
          fill: request['fill'] as bool?,
          textScale: (request['textScale'] as num?)?.toDouble(),
          dock: request['dock'] == null
              ? null
              : PrismTabBarPlacement.values.byName(request['dock'] as String),
        );
        state.editorFocus.unfocus();
        await WidgetsBinding.instance.endOfFrame;
      }
      if (request['op'] == 'keyboard') {
        state.scroll.jumpTo(state.scroll.position.maxScrollExtent);
        await WidgetsBinding.instance.endOfFrame;
        state.editorFocus.requestFocus();
      }
      if (request['op'] == 'state') {
        final geometry = <String, Object?>{};
        void visit(Element element) {
          final widget = element.widget;
          if (widget.key is ValueKey<String>) {
            final box = element.findRenderObject();
            if (box is RenderBox && box.hasSize) {
              geometry[(widget.key as ValueKey<String>).value] = screenFrame(
                box,
              );
            }
          }
          element.visitChildElements(visit);
        }

        visit(WidgetsBinding.instance.rootElement!);
        final view = WidgetsBinding.instance.platformDispatcher.views.first;
        return jsonEncode({
          'errors': errors,
          'viewSize': [
            view.physicalSize.width / view.devicePixelRatio,
            view.physicalSize.height / view.devicePixelRatio,
          ],
          'geometry': geometry,
          'keyboard': view.viewInsets.bottom / view.devicePixelRatio,
          'tab': state.tab,
          'saves': state.saves,
          'favorites': state.favorites,
        });
      }
      return 'ok';
    },
  );
  await Prism.initialize();
  runApp(CompositionExample(key: key));
}
