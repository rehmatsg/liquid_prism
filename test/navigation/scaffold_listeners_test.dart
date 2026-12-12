import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism/src/navigation/system_chrome_data.dart'
    show SystemChromeListener;

final class _ListenerProbe extends ChangeNotifier {
  bool listens(Object listenable) =>
      (listenable as ChangeNotifier).hasListeners;
}

void main() {
  testWidgets('a disposed scaffold stops listening to app-wide chrome', (
    tester,
  ) async {
    final probe = _ListenerProbe();
    final island = SystemChromeListener.instance.island;
    final chrome = SystemChromeListener.instance.value;
    expect(probe.listens(island), isFalse);
    expect(probe.listens(chrome), isFalse);

    await tester.pumpWidget(
      const CupertinoApp(home: PrismScaffold(body: SizedBox.expand())),
    );
    expect(probe.listens(island), isTrue);
    expect(probe.listens(chrome), isTrue);

    await tester.pumpWidget(const SizedBox());
    expect(probe.listens(island), isFalse);
    expect(probe.listens(chrome), isFalse);
  });
}
