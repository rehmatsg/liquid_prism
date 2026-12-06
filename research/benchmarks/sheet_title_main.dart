import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:liquid_prism/liquid_prism.dart';
import 'package:liquid_prism_example/features/components/pages/scaffold_lab/scaffold_lab_page.dart';
import 'package:liquid_prism_example/features/components/pages/sheet_route.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prism.initialize();
  runApp(
    const CupertinoApp(debugShowCheckedModeBanner: false, home: _SheetHost()),
  );
}

class _SheetHost extends StatefulWidget {
  const new();

  @override
  State<_SheetHost> createState() => _SheetHostState();
}

class _SheetHostState extends State<_SheetHost> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 1), () {
      if (!mounted) return;
      unawaited(
        Navigator.of(context, rootNavigator: true).push(
          ShowcaseSheetRoute.fitted(
            context,
            scrollableBuilder: (_, controller) =>
                ScaffoldLabPage(sheet: true, scrollController: controller),
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) => const ScaffoldLabPage();
}
